import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:emanga_app/Manga/manga_detail.dart';
import 'package:emanga_app/Model/manga_model.dart';
import 'package:emanga_app/core/app_theme.dart';
import 'package:emanga_app/core/cover_art.dart';
import 'package:emanga_app/services/catalog_store.dart';
import 'package:emanga_app/services/library_store.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _controller = TextEditingController();
  final CatalogStore _catalog = CatalogStore.instance;
  final LibraryStore _library = LibraryStore.instance;

  static const List<String> _popularGenres = [
    'Action',
    'Fantasy',
    'Horror',
    'Adventure',
    'Comedy',
    'Sports',
  ];

  @override
  void initState() {
    super.initState();
    _catalog.load();
    _library.init();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<MangaModel> _filterCatalog(String query) {
    final trimmed = query.trim().toLowerCase();
    final items = _catalog.browsableCatalog;
    if (trimmed.isEmpty) return items;

    return items.where((m) {
      return m.title.toLowerCase().contains(trimmed) ||
          (m.genre ?? '').toLowerCase().contains(trimmed) ||
          m.description.toLowerCase().contains(trimmed);
    }).toList();
  }

  void _applyQuery(String value) {
    _controller.text = value;
    _controller.selection = TextSelection.collapsed(offset: value.length);
  }

  void _openDetail(MangaModel item, String heroTag) {
    HapticFeedback.lightImpact();
    if (_controller.text.trim().isNotEmpty) {
      _library.addRecentSearch(_controller.text.trim());
    } else {
      _library.addRecentSearch(item.title);
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MangaDetailScreen(
          mangaId: item.id,
          title: item.title,
          genre: item.subtitleLabel,
          coverImageUrl: item.coverImageUrl,
          heroTag: heroTag,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textPrimary,
            size: 20,
          ),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'Search',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        top: false,
        child: AnimatedBuilder(
          animation: Listenable.merge([_controller, _catalog, _library]),
          builder: (context, _) {
            final query = _controller.text.trim();
            final results = _filterCatalog(query);
            final recent = _library.recentSearches;

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                _buildSearchBar(query.isNotEmpty),
                const SizedBox(height: 22),

                if (query.isEmpty) ...[
                  if (recent.isNotEmpty) ...[
                    const _SectionLabel('Recent searches'),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: recent
                          .map(
                            (s) => _chip(
                              s,
                              onTap: () => _applyQuery(s),
                              onRemove: () => _library.removeRecentSearch(s),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 22),
                  ],
                  const _SectionLabel('Browse by genre'),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _popularGenres.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, i) => _chip(
                        _popularGenres[i],
                        onTap: () => _applyQuery(_popularGenres[i]),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const _SectionLabel('Popular series'),
                  const SizedBox(height: 10),
                  ...results.take(6).map((item) {
                    final heroTag = 'search-popular-${item.id}';
                    return _MangaResultTile(
                      manga: item,
                      heroTag: heroTag,
                      onTap: () => _openDetail(item, heroTag),
                    );
                  }),
                ] else ...[
                  Text(
                    '${results.length} result${results.length == 1 ? '' : 's'} for "$query"',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (results.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 36,
                        horizontal: 20,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.search_off_rounded,
                            color: AppColors.textMuted,
                            size: 36,
                          ),
                          SizedBox(height: 10),
                          Text(
                            'No matching titles found',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Try another title or browse by genre.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...results.map((item) {
                      final heroTag = 'search-result-${item.id}';
                      return _MangaResultTile(
                        manga: item,
                        heroTag: heroTag,
                        onTap: () => _openDetail(item, heroTag),
                      );
                    }),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSearchBar(bool hasText) {
    return TextField(
      controller: _controller,
      style: const TextStyle(color: AppColors.textPrimary),
      cursorColor: AppColors.accent,
      textInputAction: TextInputAction.search,
      onSubmitted: (value) => _library.addRecentSearch(value),
      decoration: InputDecoration(
        hintText: 'Search titles or genres...',
        prefixIcon:
            const Icon(Icons.search_rounded, color: AppColors.textSecondary),
        suffixIcon: hasText
            ? IconButton(
                icon: const Icon(
                  Icons.close_rounded,
                  color: AppColors.textSecondary,
                ),
                onPressed: _controller.clear,
              )
            : null,
        filled: true,
        fillColor: AppColors.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
        ),
      ),
    );
  }

  Widget _chip(
    String label, {
    required VoidCallback onTap,
    VoidCallback? onRemove,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (onRemove != null) ...[
              const SizedBox(width: 6),
              GestureDetector(
                onTap: onRemove,
                child: const Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MangaResultTile extends StatelessWidget {
  const _MangaResultTile({
    required this.manga,
    required this.heroTag,
    required this.onTap,
  });

  final MangaModel manga;
  final String heroTag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Hero(
              tag: heroTag,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 48,
                  height: 64,
                  child: MangaCoverImage(
                    title: manga.title,
                    imageUrl: manga.coverImageUrl,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    manga.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    manga.subtitleLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.north_east_rounded,
              color: AppColors.textSecondary,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
