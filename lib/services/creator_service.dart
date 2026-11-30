import 'dart:io';
import 'package:dio/dio.dart';

import 'package:emanga_app/Model/auth_user.dart';
import 'package:emanga_app/Model/chapter_model.dart';
import 'package:emanga_app/Model/manga_model.dart';
import 'package:emanga_app/Model/payment_models.dart';
import 'package:emanga_app/services/api_client.dart';
import 'package:emanga_app/services/session_controller.dart';

class CreatorService {
  static const int maxCoverBytes = 5 * 1024 * 1024; // 5 MB
  static const int maxPdfBytes = 50 * 1024 * 1024; // 50 MB

  static const Set<String> _allowedCoverExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
  };

  final ApiClient _apiClient = ApiClient();
  final SessionController _session = SessionController.instance;

  /// Activates creator access for the signed-in account and immediately stores
  /// the newly minted JWT + role so subsequent creator requests succeed.
  Future<AuthUser> becomeCreator() async {
    try {
      final currentSession = await _apiClient.getUserSession();
      final response = await _apiClient.dio.post('/api/v1/users/become-creator');
      final data = response.data;

      if (data is! Map) {
        throw Exception('Unexpected response from server while activating creator mode.');
      }

      await _session.applyAuthResponse(
        data,
        fallbackEmail: currentSession['email'] ?? '',
        fallbackUsername: currentSession['name'] ?? 'Reader',
      );

      final updatedUser = _session.user;
      if (updatedUser == null) {
        throw Exception('Session could not be updated after activation.');
      }
      return updatedUser;
    } catch (e) {
      throw Exception(parseError(e));
    }
  }

  /// Fetches only the manga series owned by the signed-in creator.
  Future<List<MangaModel>> fetchMyManga() async {
    try {
      final response = await _apiClient.dio.get('/api/creator/manga');
      final raw = response.data;
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(MangaModel.fromJson)
          .toList();
    } catch (e) {
      throw Exception(parseError(e));
    }
  }

  /// Creates a new manga series with a multipart cover image upload (<= 5 MB).
  Future<MangaModel> createMangaWithCover({
    required String title,
    required String author,
    required String description,
    required String status,
    required File coverFile,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
  }) async {
    await _validateCoverFile(coverFile);

    final fileName = _fileNameFromPath(coverFile.path);
    final ext = _extensionOf(fileName);
    final mimeSubtype = ext == 'jpg' ? 'jpeg' : ext;

    final formData = FormData.fromMap({
      'title': title.trim(),
      'author': author.trim(),
      'description': description.trim(),
      'status': status.trim().toUpperCase(),
      'cover': await MultipartFile.fromFile(
        coverFile.path,
        filename: fileName,
        contentType: DioMediaType('image', mimeSubtype),
      ),
    });

    try {
      final response = await _apiClient.dio.post(
        '/api/v1/manga',
        data: formData,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        options: Options(
          contentType: 'multipart/form-data',
          sendTimeout: const Duration(minutes: 2),
          receiveTimeout: const Duration(minutes: 2),
        ),
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        return MangaModel.fromJson(data);
      }
      if (data is Map) {
        return MangaModel.fromJson(Map<String, dynamic>.from(data));
      }
      return MangaModel(
        id: 0,
        title: title.trim(),
        description: description.trim(),
        author: author.trim(),
        status: status.trim().toUpperCase(),
      );
    } catch (e) {
      if (e is DioException && e.type == DioExceptionType.cancel) {
        rethrow;
      }
      throw Exception(parseError(e));
    }
  }

  /// Fetches ordered chapters for a series.
  Future<List<ChapterModel>> fetchChapters(int mangaId) async {
    try {
      final response = await _apiClient.dio.get(
        '/api/v1/manga/$mangaId/chapters',
      );
      final raw = response.data;
      if (raw is! List) return const [];
      final chapters = raw
          .whereType<Map<String, dynamic>>()
          .map(ChapterModel.fromJson)
          .toList();
      chapters.sort((a, b) => a.chapterNumber.compareTo(b.chapterNumber));
      return chapters;
    } catch (e) {
      throw Exception(parseError(e));
    }
  }

  /// Uploads a PDF chapter (<= 50 MB) with progress callback and cancel support.
  Future<ChapterModel> uploadChapterWithProgress({
    required int mangaId,
    required int chapterNumber,
    required String title,
    required File pdfFile,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
  }) async {
    await _validatePdfFile(pdfFile);

    final fileName = _fileNameFromPath(pdfFile.path);
    final formData = FormData.fromMap({
      'chapterNumber': chapterNumber,
      'title': title.trim(),
      'file': await MultipartFile.fromFile(
        pdfFile.path,
        filename: fileName,
        contentType: DioMediaType('application', 'pdf'),
      ),
    });

    try {
      final response = await _apiClient.dio.post(
        '/api/v1/manga/$mangaId/chapters',
        data: formData,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        options: Options(
          contentType: 'multipart/form-data',
          sendTimeout: const Duration(minutes: 2),
          receiveTimeout: const Duration(minutes: 2),
        ),
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        return ChapterModel.fromJson(data);
      }
      if (data is Map) {
        return ChapterModel.fromJson(Map<String, dynamic>.from(data));
      }
      return ChapterModel(
        id: 0,
        mangaId: mangaId,
        chapterNumber: chapterNumber,
        title: title.trim(),
      );
    } catch (e) {
      if (e is DioException && e.type == DioExceptionType.cancel) {
        rethrow;
      }
      throw Exception(parseError(e));
    }
  }

  Future<void> deleteChapter({
    required int mangaId,
    required int chapterId,
  }) async {
    try {
      await _apiClient.dio.delete(
        '/api/v1/manga/$mangaId/chapters/$chapterId',
      );
    } catch (e) {
      throw Exception(parseError(e));
    }
  }

  Future<void> deleteManga(int mangaId) async {
    try {
      await _apiClient.dio.delete('/api/v1/manga/$mangaId');
    } catch (e) {
      throw Exception(parseError(e));
    }
  }

  /// Fetches creator earnings, available balance, pricing settings, and payout history.
  Future<CreatorRevenueSummary> fetchRevenue() async {
    try {
      final response = await _apiClient.dio.get('/api/creator/revenue');
      final raw = response.data;
      final map = raw is Map<String, dynamic>
          ? raw
          : raw is Map
              ? Map<String, dynamic>.from(raw)
              : <String, dynamic>{};
      return CreatorRevenueSummary.fromJson(map);
    } catch (e) {
      throw Exception(parseError(e));
    }
  }

  /// Submits a creator UPI payout request for the available balance.
  Future<CreatorPayoutEntry?> requestPayout(String upiId) async {
    try {
      final response = await _apiClient.dio.post(
        '/api/creator/payouts/request',
        data: {'upiId': upiId.trim()},
      );
      if (response.data is Map) {
        return CreatorPayoutEntry.fromJson(
          Map<String, dynamic>.from(response.data as Map),
        );
      }
      return null;
    } catch (e) {
      throw Exception(parseError(e));
    }
  }

  /// Updates series-level custom pricing or switches back to platform defaults.
  Future<void> updateMangaPricing({
    required int mangaId,
    required bool usePlatformDefault,
    int? customPriceInr,
    int? freeChapterLimit,
  }) async {
    try {
      await _apiClient.dio.patch(
        '/api/creator/manga/$mangaId/pricing',
        data: {
          'usePlatformDefault': usePlatformDefault,
          if (!usePlatformDefault && customPriceInr != null)
            'customPriceInr': customPriceInr,
          if (!usePlatformDefault && freeChapterLimit != null)
            'freeChapterLimit': freeChapterLimit,
        },
      );
    } catch (e) {
      throw Exception(parseError(e));
    }
  }

  Future<void> _validateCoverFile(File file) async {
    if (!await file.exists()) {
      throw Exception('Selected cover image file could not be found.');
    }
    final ext = _extensionOf(file.path);
    if (!_allowedCoverExtensions.contains(ext)) {
      throw Exception('Cover image must be a JPG, PNG, or WebP file.');
    }
    final size = await file.length();
    if (size <= 0) {
      throw Exception('Selected cover image is empty.');
    }
    if (size > maxCoverBytes) {
      throw Exception('Cover image must be 5 MB or smaller.');
    }
  }

  Future<void> _validatePdfFile(File file) async {
    if (!await file.exists()) {
      throw Exception('Selected PDF file could not be found.');
    }
    final ext = _extensionOf(file.path);
    if (ext != 'pdf') {
      throw Exception('Only PDF files are supported for chapter uploads.');
    }
    final size = await file.length();
    if (size <= 0) {
      throw Exception('Selected PDF file is empty.');
    }
    if (size > maxPdfBytes) {
      throw Exception('Chapter PDF must be 50 MB or smaller.');
    }
  }

  static String parseError(Object error) {
    if (error is DioException) {
      if (error.type == DioExceptionType.cancel) {
        return 'Upload cancelled.';
      }
      if (error.response?.statusCode == 403) {
        return 'Creator permission required for this action.';
      }
      if (error.response?.statusCode == 413) {
        return 'File exceeds the server upload size limit.';
      }
    }
    return ApiClient.formatError(error);
  }

  static String _fileNameFromPath(String path) {
    final normalized = path.replaceAll('\\', '/');
    final idx = normalized.lastIndexOf('/');
    return idx >= 0 ? normalized.substring(idx + 1) : normalized;
  }

  static String _extensionOf(String path) {
    final name = _fileNameFromPath(path).toLowerCase();
    final dot = name.lastIndexOf('.');
    return dot >= 0 && dot < name.length - 1 ? name.substring(dot + 1) : '';
  }
}
