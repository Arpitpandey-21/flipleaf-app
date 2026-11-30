import 'package:emanga_app/Model/chapter_model.dart';
import 'package:emanga_app/Model/manga_model.dart';
import 'package:emanga_app/services/api_client.dart';

class MangaService {
  final ApiClient _apiClient = ApiClient();

  Future<List<MangaModel>> fetchAllManga() async {
    final response = await _apiClient.dio.get('/api/v1/manga');
    final raw = response.data;
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(MangaModel.fromJson)
        .toList();
  }

  Future<List<ChapterModel>> fetchChapters(int mangaId) async {
    final response = await _apiClient.dio.get(
      '/api/v1/manga/$mangaId/chapters',
    );
    final raw = response.data;
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(ChapterModel.fromJson)
        .toList();
  }
}
