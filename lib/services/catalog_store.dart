import 'package:flutter/foundation.dart';

import 'package:emanga_app/Model/manga_model.dart';
import 'package:emanga_app/services/api_client.dart';
import 'package:emanga_app/services/manga_service.dart';

/// Shared catalog repository so Home, Discover, and Search operate on a
/// consistent list of live manga items without duplicate network calls.
class CatalogStore extends ChangeNotifier {
  CatalogStore._internal();

  static final CatalogStore instance = CatalogStore._internal();

  final MangaService _mangaService = MangaService();

  List<MangaModel> _mangas = [];
  bool _isLoading = false;
  bool _hasLoadedOnce = false;
  String? _errorMessage;

  List<MangaModel> get mangas => List.unmodifiable(_mangas);
  bool get isLoading => _isLoading;
  bool get hasLoadedOnce => _hasLoadedOnce;
  String? get errorMessage => _errorMessage;

  /// Preview titles shown cleanly when the backend isn't reachable yet
  /// so Discover and Search remain browsable rather than empty.
  static const List<MangaModel> previewCatalog = [
    MangaModel(
      id: 1,
      title: 'Solo Leveling',
      description: 'An E-rank hunter awakens a hidden system that lets him level up without limits.',
      genre: 'Action • Fantasy',
      status: 'COMPLETED',
      rating: 4.9,
      chapterCount: 179,
    ),
    MangaModel(
      id: 2,
      title: 'Jujutsu Kaisen',
      description: 'Yuji Itadori swallows a cursed talisman and enters a secret war against curses.',
      genre: 'Dark Fantasy',
      status: 'COMPLETED',
      rating: 4.8,
      chapterCount: 271,
    ),
    MangaModel(
      id: 3,
      title: 'One Piece',
      description: 'Monkey D. Luffy sails across the Grand Line in search of the legendary treasure.',
      genre: 'Adventure',
      status: 'ONGOING',
      rating: 4.9,
      chapterCount: 1120,
    ),
    MangaModel(
      id: 4,
      title: 'Chainsaw Man',
      description: 'Denji merges with his devil dog Pochita to survive a brutal world of devil hunters.',
      genre: 'Action • Horror',
      status: 'ONGOING',
      rating: 4.7,
      chapterCount: 170,
    ),
    MangaModel(
      id: 5,
      title: 'Dandadan',
      description: 'Two high schoolers clash over aliens and ghosts—and discover both are real.',
      genre: 'Action • Comedy',
      status: 'ONGOING',
      rating: 4.8,
      chapterCount: 150,
    ),
    MangaModel(
      id: 6,
      title: 'Blue Lock',
      description: 'Three hundred strikers enter an intense football facility to forge Japan\'s egoist ace.',
      genre: 'Sports',
      status: 'ONGOING',
      rating: 4.7,
      chapterCount: 260,
    ),
  ];

  /// Returns live catalog if available, otherwise falls back to preview catalog
  /// for browsing screens (Discover/Search).
  List<MangaModel> get browsableCatalog =>
      _mangas.isNotEmpty ? _mangas : previewCatalog;

  Future<void> load({bool force = false}) async {
    if (_isLoading) return;
    if (_hasLoadedOnce && !force && _errorMessage == null) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetched = await _mangaService.fetchAllManga();
      _mangas = fetched;
      _hasLoadedOnce = true;
      _errorMessage = null;
    } catch (e) {
      _hasLoadedOnce = true;
      _errorMessage = ApiClient.formatError(e);
      debugPrint('CATALOG FETCH ERROR: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
