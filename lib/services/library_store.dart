import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

import 'package:emanga_app/Model/manga_model.dart';
import 'package:emanga_app/services/api_client.dart';

class ReadingHistoryEntry {
  const ReadingHistoryEntry({
    required this.mangaId,
    required this.title,
    required this.genre,
    this.coverImageUrl,
    required this.chapterId,
    required this.chapterNumber,
    required this.chapterTitle,
    required this.currentPage,
    required this.totalPages,
    required this.updatedAtMillis,
  });

  final int mangaId;
  final String title;
  final String genre;
  final String? coverImageUrl;
  final int chapterId;
  final int chapterNumber;
  final String chapterTitle;
  final int currentPage;
  final int totalPages;
  final int updatedAtMillis;

  double get progress {
    if (totalPages <= 0) return 0.12;
    return (currentPage / totalPages).clamp(0.05, 1.0);
  }

  String get progressLabel {
    if (totalPages > 0) {
      return 'Ch. $chapterNumber • Page $currentPage/$totalPages';
    }
    return 'Ch. $chapterNumber • $chapterTitle';
  }

  factory ReadingHistoryEntry.fromJson(Map<String, dynamic> json) {
    return ReadingHistoryEntry(
      mangaId: (json['mangaId'] as num?)?.toInt() ?? 0,
      title: (json['title'] ?? '').toString(),
      genre: (json['genre'] ?? 'Manga').toString(),
      coverImageUrl: json['coverImageUrl']?.toString(),
      chapterId: (json['chapterId'] as num?)?.toInt() ?? 0,
      chapterNumber: (json['chapterNumber'] as num?)?.toInt() ?? 1,
      chapterTitle: (json['chapterTitle'] ?? 'Chapter').toString(),
      currentPage: (json['currentPage'] as num?)?.toInt() ?? 1,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 0,
      updatedAtMillis: (json['updatedAtMillis'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'mangaId': mangaId,
      'title': title,
      'genre': genre,
      if (coverImageUrl != null) 'coverImageUrl': coverImageUrl,
      'chapterId': chapterId,
      'chapterNumber': chapterNumber,
      'chapterTitle': chapterTitle,
      'currentPage': currentPage,
      'totalPages': totalPages,
      'updatedAtMillis': updatedAtMillis,
    };
  }
}

class DownloadedChapterEntry {
  const DownloadedChapterEntry({
    required this.mangaId,
    required this.mangaTitle,
    required this.mangaGenre,
    this.coverImageUrl,
    required this.chapterId,
    required this.chapterNumber,
    required this.chapterTitle,
    required this.localFilePath,
    required this.fileSizeBytes,
    required this.downloadedAtMillis,
  });

  final int mangaId;
  final String mangaTitle;
  final String mangaGenre;
  final String? coverImageUrl;
  final int chapterId;
  final int chapterNumber;
  final String chapterTitle;
  final String localFilePath;
  final int fileSizeBytes;
  final int downloadedAtMillis;

  String get sizeLabel {
    if (fileSizeBytes <= 0) return 'PDF';
    final mb = fileSizeBytes / (1024 * 1024);
    if (mb >= 0.1) return '${mb.toStringAsFixed(1)} MB';
    final kb = (fileSizeBytes / 1024).round();
    return '$kb KB';
  }

  factory DownloadedChapterEntry.fromJson(Map<String, dynamic> json) {
    return DownloadedChapterEntry(
      mangaId: (json['mangaId'] as num?)?.toInt() ?? 0,
      mangaTitle: (json['mangaTitle'] ?? '').toString(),
      mangaGenre: (json['mangaGenre'] ?? 'Manga').toString(),
      coverImageUrl: json['coverImageUrl']?.toString(),
      chapterId: (json['chapterId'] as num?)?.toInt() ?? 0,
      chapterNumber: (json['chapterNumber'] as num?)?.toInt() ?? 1,
      chapterTitle: (json['chapterTitle'] ?? 'Chapter').toString(),
      localFilePath: (json['localFilePath'] ?? '').toString(),
      fileSizeBytes: (json['fileSizeBytes'] as num?)?.toInt() ?? 0,
      downloadedAtMillis: (json['downloadedAtMillis'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'mangaId': mangaId,
      'mangaTitle': mangaTitle,
      'mangaGenre': mangaGenre,
      if (coverImageUrl != null) 'coverImageUrl': coverImageUrl,
      'chapterId': chapterId,
      'chapterNumber': chapterNumber,
      'chapterTitle': chapterTitle,
      'localFilePath': localFilePath,
      'fileSizeBytes': fileSizeBytes,
      'downloadedAtMillis': downloadedAtMillis,
    };
  }
}

/// Persisted local state for Saved Series, Reading History, Offline Downloads,
/// Recent Searches, and Reader Preferences.
class LibraryStore extends ChangeNotifier {
  LibraryStore._internal();

  static final LibraryStore instance = LibraryStore._internal();

  static const _keySaved = 'flipleaf_saved_series_v1';
  static const _keyHistory = 'flipleaf_reading_history_v1';
  static const _keyDownloads = 'flipleaf_downloads_v1';
  static const _keySearches = 'flipleaf_recent_searches_v1';
  static const _keyPrefs = 'flipleaf_preferences_v1';

  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final ApiClient _apiClient = ApiClient();

  bool _initialized = false;
  List<MangaModel> _savedManga = [];
  List<ReadingHistoryEntry> _history = [];
  List<DownloadedChapterEntry> _downloads = [];
  final Map<int, double> _activeDownloads = {};
  List<String> _recentSearches = ['Solo Leveling', 'Dandadan', 'Blue Lock'];

  bool _notificationsEnabled = true;
  bool _autoHideReaderChrome = true;
  String _language = 'English';

  List<MangaModel> get savedManga => List.unmodifiable(_savedManga);
  List<ReadingHistoryEntry> get history => List.unmodifiable(_history);
  List<DownloadedChapterEntry> get downloads => List.unmodifiable(_downloads);
  List<String> get recentSearches => List.unmodifiable(_recentSearches);

  bool get notificationsEnabled => _notificationsEnabled;
  bool get autoHideReaderChrome => _autoHideReaderChrome;
  String get language => _language;

  int get totalChaptersStarted => _history.length;

  double? activeDownloadProgress(int chapterId) => _activeDownloads[chapterId];

  bool isDownloading(int chapterId) => _activeDownloads.containsKey(chapterId);

  DownloadedChapterEntry? getDownloadedChapter(int chapterId) {
    for (final item in _downloads) {
      if (item.chapterId == chapterId) return item;
    }
    return null;
  }

  bool isDownloaded(int chapterId) => getDownloadedChapter(chapterId) != null;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    try {
      final results = await Future.wait([
        _storage.read(key: _keySaved),
        _storage.read(key: _keyHistory),
        _storage.read(key: _keyDownloads),
        _storage.read(key: _keySearches),
        _storage.read(key: _keyPrefs),
      ]);

      final savedRaw = results[0];
      if (savedRaw != null && savedRaw.isNotEmpty) {
        final decoded = jsonDecode(savedRaw) as List<dynamic>;
        _savedManga = decoded
            .whereType<Map<String, dynamic>>()
            .map(MangaModel.fromJson)
            .toList();
      }

      final historyRaw = results[1];
      if (historyRaw != null && historyRaw.isNotEmpty) {
        final decoded = jsonDecode(historyRaw) as List<dynamic>;
        _history = decoded
            .whereType<Map<String, dynamic>>()
            .map(ReadingHistoryEntry.fromJson)
            .toList()
          ..sort((a, b) => b.updatedAtMillis.compareTo(a.updatedAtMillis));
      }

      final downloadsRaw = results[2];
      if (downloadsRaw != null && downloadsRaw.isNotEmpty) {
        final decoded = jsonDecode(downloadsRaw) as List<dynamic>;
        _downloads = decoded
            .whereType<Map<String, dynamic>>()
            .map(DownloadedChapterEntry.fromJson)
            .where(
              (entry) =>
                  !kIsWeb &&
                  entry.localFilePath.isNotEmpty &&
                  File(entry.localFilePath).existsSync(),
            )
            .toList()
          ..sort((a, b) => b.downloadedAtMillis.compareTo(a.downloadedAtMillis));
      }

      final searchesRaw = results[3];
      if (searchesRaw != null && searchesRaw.isNotEmpty) {
        final decoded = jsonDecode(searchesRaw) as List<dynamic>;
        _recentSearches = decoded.map((e) => e.toString()).toList();
      }

      final prefsRaw = results[4];
      if (prefsRaw != null && prefsRaw.isNotEmpty) {
        final decoded = jsonDecode(prefsRaw) as Map<String, dynamic>;
        _notificationsEnabled = decoded['notificationsEnabled'] as bool? ?? true;
        _autoHideReaderChrome = decoded['autoHideReaderChrome'] as bool? ?? true;
        _language = decoded['language']?.toString() ?? 'English';
      }

      notifyListeners();
    } catch (_) {
      // Safe fallback when secure storage isn't available (e.g., widget tests).
    }
  }

  bool isSaved({int? mangaId, required String title}) {
    final normalizedTitle = title.toLowerCase().trim();
    return _savedManga.any(
      (m) =>
          (mangaId != null && mangaId > 0 && m.id == mangaId) ||
          m.title.toLowerCase().trim() == normalizedTitle,
    );
  }

  Future<bool> toggleSaved(MangaModel manga) async {
    final normalizedTitle = manga.title.toLowerCase().trim();
    final existingIndex = _savedManga.indexWhere(
      (m) =>
          (manga.id > 0 && m.id == manga.id) ||
          m.title.toLowerCase().trim() == normalizedTitle,
    );

    final bool nowSaved;
    if (existingIndex >= 0) {
      _savedManga.removeAt(existingIndex);
      nowSaved = false;
    } else {
      _savedManga.insert(0, manga);
      nowSaved = true;
    }

    notifyListeners();
    await _persist(_keySaved, jsonEncode(_savedManga.map((e) => e.toJson()).toList()));
    return nowSaved;
  }

  Future<DownloadedChapterEntry> downloadChapter({
    required int mangaId,
    required String mangaTitle,
    required String mangaGenre,
    String? coverImageUrl,
    required int chapterId,
    required int chapterNumber,
    required String chapterTitle,
  }) async {
    if (kIsWeb) {
      throw Exception('Offline downloads are available on mobile and desktop apps.');
    }
    if (_activeDownloads.containsKey(chapterId)) {
      throw Exception('Download already in progress.');
    }

    final token = await _apiClient.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Sign in first to download chapters for offline reading.');
    }

    _activeDownloads[chapterId] = 0.0;
    notifyListeners();

    File? targetFile;
    try {
      final baseDir = await getApplicationDocumentsDirectory();
      final offlineDir = Directory('${baseDir.path}/flipleaf_offline');
      if (!await offlineDir.exists()) {
        await offlineDir.create(recursive: true);
      }

      final filePath = '${offlineDir.path}/manga_${mangaId}_ch_$chapterId.pdf';
      targetFile = File(filePath);
      if (await targetFile.exists()) {
        await targetFile.delete();
      }

      final url =
          '${ApiClient.baseUrl}/api/v1/manga/$mangaId/chapters/$chapterId/pdf';

      await _apiClient.dio.download(
        url,
        filePath,
        options: Options(
          receiveTimeout: const Duration(minutes: 2),
          responseType: ResponseType.bytes,
        ),
        onReceiveProgress: (received, total) {
          if (total <= 0) return;
          _activeDownloads[chapterId] = (received / total).clamp(0.0, 1.0);
          notifyListeners();
        },
      );

      final size = await targetFile.exists() ? await targetFile.length() : 0;
      if (size <= 0) {
        throw Exception('Downloaded chapter file was empty.');
      }

      final entry = DownloadedChapterEntry(
        mangaId: mangaId,
        mangaTitle: mangaTitle,
        mangaGenre: mangaGenre,
        coverImageUrl: coverImageUrl,
        chapterId: chapterId,
        chapterNumber: chapterNumber,
        chapterTitle: chapterTitle,
        localFilePath: filePath,
        fileSizeBytes: size,
        downloadedAtMillis: DateTime.now().millisecondsSinceEpoch,
      );

      _downloads.removeWhere((d) => d.chapterId == chapterId);
      _downloads.insert(0, entry);
      _activeDownloads.remove(chapterId);
      notifyListeners();

      await _persist(
        _keyDownloads,
        jsonEncode(_downloads.map((e) => e.toJson()).toList()),
      );
      return entry;
    } catch (e) {
      _activeDownloads.remove(chapterId);
      if (targetFile != null && await targetFile.exists()) {
        await targetFile.delete();
      }
      notifyListeners();
      throw Exception(ApiClient.formatError(e));
    }
  }

  Future<void> removeDownload(int chapterId) async {
    final existing = getDownloadedChapter(chapterId);
    if (existing != null && !kIsWeb && existing.localFilePath.isNotEmpty) {
      try {
        final file = File(existing.localFilePath);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {}
    }

    _downloads.removeWhere((d) => d.chapterId == chapterId);
    notifyListeners();
    await _persist(
      _keyDownloads,
      jsonEncode(_downloads.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> clearDownloads() async {
    for (final entry in _downloads) {
      if (!kIsWeb && entry.localFilePath.isNotEmpty) {
        try {
          final file = File(entry.localFilePath);
          if (await file.exists()) {
            await file.delete();
          }
        } catch (_) {}
      }
    }
    _downloads.clear();
    notifyListeners();
    await _persist(_keyDownloads, jsonEncode(const []));
  }

  Future<void> recordReadingProgress({
    required int mangaId,
    required String title,
    required String genre,
    String? coverImageUrl,
    required int chapterId,
    required int chapterNumber,
    required String chapterTitle,
    required int currentPage,
    required int totalPages,
  }) async {
    final entry = ReadingHistoryEntry(
      mangaId: mangaId,
      title: title,
      genre: genre,
      coverImageUrl: coverImageUrl,
      chapterId: chapterId,
      chapterNumber: chapterNumber,
      chapterTitle: chapterTitle,
      currentPage: currentPage,
      totalPages: totalPages,
      updatedAtMillis: DateTime.now().millisecondsSinceEpoch,
    );

    _history.removeWhere((item) => item.mangaId == mangaId);
    _history.insert(0, entry);
    if (_history.length > 30) {
      _history = _history.sublist(0, 30);
    }

    notifyListeners();
    await _persist(_keyHistory, jsonEncode(_history.map((e) => e.toJson()).toList()));
  }

  Future<void> clearHistory() async {
    _history.clear();
    notifyListeners();
    await _persist(_keyHistory, jsonEncode(const []));
  }

  Future<void> addRecentSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    _recentSearches.removeWhere(
      (q) => q.toLowerCase() == trimmed.toLowerCase(),
    );
    _recentSearches.insert(0, trimmed);
    if (_recentSearches.length > 8) {
      _recentSearches = _recentSearches.sublist(0, 8);
    }

    notifyListeners();
    await _persist(_keySearches, jsonEncode(_recentSearches));
  }

  Future<void> removeRecentSearch(String query) async {
    _recentSearches.remove(query);
    notifyListeners();
    await _persist(_keySearches, jsonEncode(_recentSearches));
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    _notificationsEnabled = enabled;
    notifyListeners();
    await _savePrefs();
  }

  Future<void> setAutoHideReaderChrome(bool enabled) async {
    _autoHideReaderChrome = enabled;
    notifyListeners();
    await _savePrefs();
  }

  Future<void> setLanguage(String language) async {
    _language = language;
    notifyListeners();
    await _savePrefs();
  }

  Future<void> _savePrefs() async {
    await _persist(
      _keyPrefs,
      jsonEncode({
        'notificationsEnabled': _notificationsEnabled,
        'autoHideReaderChrome': _autoHideReaderChrome,
        'language': _language,
      }),
    );
  }

  Future<void> _persist(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (_) {
      // Ignore storage write errors in non-platform test environments.
    }
  }
}
