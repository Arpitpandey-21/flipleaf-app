import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:emanga_app/Manga/manga_detail.dart';
import 'package:emanga_app/Model/manga_model.dart';
import 'package:emanga_app/core/app_theme.dart';
import 'package:emanga_app/core/cover_art.dart';
import 'package:emanga_app/services/catalog_store.dart';

class Category extends StatefulWidget {
  const Category({super.key, this.onSearchTap});

  final VoidCallback? onSearchTap;

  @override
  State<Category> createState() => _CategoryState();
}

class _CategoryState extends State<Category> {
  static const List<String> _filters = [
    'All',
    'Action',
    'Fantasy',
    'Adventure',
    'Horror',
    'Comedy',
    'Sports',
    'Ongoing',
    'Completed',
  ];

  final CatalogStore _catalog = CatalogStore.instance;
  String _selected = 'All';

  @override
  void initState() {
    super.initState();
    _catalog.load();
  }

  List<MangaModel> _applyFilter(List<MangaModel> items) {
    if (_selected == 'All') return items;
    final query = _selected.toLowerCase();
    return items.where((item) {
      final status = (item.status ?? '').toLowerCase();
      final genre = (item.genre ?? '').toLowerCase();
      final desc = item.description.toLowerCase();
      return status.contains(query) ||
          genre.contains(query) ||
          desc.contains(query);
    }).toList();
  }

  void _openDetail(MangaModel item, String heroTag) {
    HapticFeedback.lightImpact();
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
    return AnimatedBuilder(
      animation: _catalog,
      builder: (context, _) {
        final filtered = _applyFilter(_catalog.browsableCatalog);

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 10, 10),
                  child: Row(
                    children: [
                      const Text(
                        'Category',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '${filtered.length} series',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: widget.onSearchTap,
                        icon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.textPrimary,
                        ),
                        tooltip: 'Search',
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    itemCount: _filters.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final label = _filters[index];
                      final active = label == _selected;
                      return ChoiceChip(
                        label: Text(label),
                        selected: active,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _selected = label);
                        },
                        selectedColor: AppColors.accentMuted,
                        backgroundColor: AppColors.surface,
                        side: BorderSide(
                          color: active ? AppColors.accent : AppColors.border,
                        ),
                        labelStyle: TextStyle(
                          color: active
                              ? AppColors.accent
                              : AppColors.textSecondary,
                          fontWeight:
                              active ? FontWeight.w700 : FontWeight.w500,
                          fontSize: 13,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        showCheckmark: false,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: filtered.isEmpty
                      ? Center(
                          child: Text(
                            'No series found in "$_selected".',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 14,
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () => _catalog.load(force: true),
                          color: AppColors.accent,
                          child: GridView.builder(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                            itemCount: filtered.length,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 14,
                              childAspectRatio: 0.57,
                            ),
                            itemBuilder: (context, index) {
                              final item = filtered[index];
                              final heroTag = 'category-${item.id}-$index';
                              return GestureDetector(
                                onTap: () => _openDetail(item, heroTag),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(11),
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            Hero(
                                              tag: heroTag,
                                              child: MangaCoverImage(
                                                title: item.title,
                                                imageUrl: item.coverImageUrl,
                                              ),
                                            ),
                                            if (item.rating != null ||
                                                item.chapterCount != null)
                                              Positioned(
                                                left: 0,
                                                right: 0,
                                                bottom: 0,
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.fromLTRB(
                                                    6,
                                                    18,
                                                    6,
                                                    6,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    gradient: LinearGradient(
                                                      begin:
                                                          Alignment.topCenter,
                                                      end: Alignment
                                                          .bottomCenter,
                                                      colors: [
                                                        Colors.transparent,
                                                        Colors.black.withValues(
                                                          alpha: 0.78,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      if (item.rating != null)
                                                        Row(
                                                          children: [
                                                            const Icon(
                                                              Icons
                                                                  .star_rounded,
                                                              color: AppColors
                                                                  .warning,
                                                              size: 12,
                                                            ),
                                                            const SizedBox(
                                                              width: 2,
                                                            ),
                                                            Text(
                                                              item.rating!
                                                                  .toStringAsFixed(
                                                                1,
                                                              ),
                                                              style:
                                                                  const TextStyle(
                                                                color: Colors
                                                                    .white,
                                                                fontSize: 10,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      if (item.chapterCount !=
                                                          null)
                                                        Text(
                                                          '${item.chapterCount} Ch',
                                                          style:
                                                              const TextStyle(
                                                            color:
                                                                Colors.white70,
                                                            fontSize: 10,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      item.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        height: 1.2,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
