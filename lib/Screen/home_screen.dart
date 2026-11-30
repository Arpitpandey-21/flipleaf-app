import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:emanga_app/Category/search_page.dart';
import 'package:emanga_app/Manga/manga_detail.dart';
import 'package:emanga_app/Manga/reader_screen.dart';
import 'package:emanga_app/Model/manga_model.dart';
import 'package:emanga_app/core/app_theme.dart';
import 'package:emanga_app/core/brand_mark.dart';
import 'package:emanga_app/core/cover_art.dart';
import 'package:emanga_app/services/catalog_store.dart';
import 'package:emanga_app/services/library_store.dart';
import 'package:emanga_app/services/session_controller.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.onSearchTap,
    this.onNotificationTap,
    this.onCategoryTap,
    this.onCreatorStudioTap,
  });

  final VoidCallback? onSearchTap;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onCategoryTap;
  final VoidCallback? onCreatorStudioTap;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PageController _pageController = PageController(viewportFraction: 0.92);
  final ValueNotifier<int> _featuredIndex = ValueNotifier<int>(0);
  final CatalogStore _catalog = CatalogStore.instance;
  final LibraryStore _library = LibraryStore.instance;
  final SessionController _session = SessionController.instance;

  @override
  void initState() {
    super.initState();
    _catalog.load();
    _library.init();
    _session.init();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _featuredIndex.dispose();
    super.dispose();
  }

  void _openDetail(MangaModel manga, String heroTag) {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MangaDetailScreen(
          mangaId: manga.id,
          title: manga.title,
          genre: manga.subtitleLabel,
          coverImageUrl: manga.coverImageUrl,
          heroTag: heroTag,
        ),
      ),
    );
  }

  void _openHistoryReader(ReadingHistoryEntry entry) {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReaderScreen(
          mangaId: entry.mangaId,
          chapterId: entry.chapterId,
          chapterTitle: 'Ch. ${entry.chapterNumber} • ${entry.chapterTitle}',
          mangaTitle: entry.title,
          mangaGenre: entry.genre,
          coverImageUrl: entry.coverImageUrl,
          chapterNumber: entry.chapterNumber,
          rawChapterTitle: entry.chapterTitle,
        ),
      ),
    );
  }

  void _openSearch() {
    if (widget.onSearchTap != null) {
      widget.onSearchTap!();
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const SearchPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_catalog, _library, _session]),
      builder: (context, _) {
        final liveMangas = _catalog.mangas;
        final mangas = _catalog.browsableCatalog;
        final history = _library.history;
        final isCreator = _session.user?.isCreator ?? false;
        final showOfflineNotice =
            _catalog.errorMessage != null && liveMangas.isEmpty;

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            bottom: false,
            child: RefreshIndicator(
              onRefresh: () => _catalog.load(force: true),
              color: AppColors.accent,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: _HomeTopBar(
                      onSearchTap: _openSearch,
                      onNotificationTap: widget.onNotificationTap,
                      onCreatorStudioTap: widget.onCreatorStudioTap,
                    ),
                  ),

                  if (showOfflineNotice)
                    SliverToBoxAdapter(
                      child: _StatusBanner(
                        message:
                            'Showing offline shelf. Connect to your server to sync live chapters.',
                        onRetry: () => _catalog.load(force: true),
                      ),
                    ),

                  // Hero Carousel
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: _catalog.isLoading && mangas.isEmpty
                          ? const SizedBox(
                              height: 310,
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.accent,
                                ),
                              ),
                            )
                          : _HeroCarousel(
                              mangas: mangas,
                              pageController: _pageController,
                              featuredIndex: _featuredIndex,
                              onTapManga: _openDetail,
                            ),
                    ),
                  ),

                  // Continue Reading / Quick Start
                  SliverToBoxAdapter(
                    child: _SectionHeader(
                      title: history.isNotEmpty
                          ? 'Continue reading'
                          : 'Quick start',
                      topPadding: 26,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 106,
                      child: history.isNotEmpty
                          ? ListView.separated(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              scrollDirection: Axis.horizontal,
                              itemCount: history.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 12),
                              itemBuilder: (context, index) {
                                final item = history[index];
                                final heroTag =
                                    'continue-${item.mangaId}-$index';
                                return _ContinueReadingCard(
                                  title: item.title,
                                  subtitle: item.progressLabel,
                                  coverImageUrl: item.coverImageUrl,
                                  progress: item.progress,
                                  heroTag: heroTag,
                                  onTap: () => _openHistoryReader(item),
                                );
                              },
                            )
                          : ListView.separated(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              scrollDirection: Axis.horizontal,
                              itemCount: mangas.take(3).length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 12),
                              itemBuilder: (context, index) {
                                final manga = mangas[index];
                                final heroTag = 'quickstart-${manga.id}-$index';
                                return _ContinueReadingCard(
                                  title: manga.title,
                                  subtitle: manga.subtitleLabel,
                                  coverImageUrl: manga.coverImageUrl,
                                  progress: null,
                                  heroTag: heroTag,
                                  onTap: () => _openDetail(manga, heroTag),
                                );
                              },
                            ),
                    ),
                  ),

                  // Creator Studio Entry right on Home Screen
                  if (widget.onCreatorStudioTap != null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                        child: _CreatorStudioHomeBanner(
                          isCreator: isCreator,
                          onTap: widget.onCreatorStudioTap!,
                        ),
                      ),
                    ),

                  // For You Grid
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 12, 12),
                      child: Row(
                        children: [
                          const Text(
                            'For you',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          if (widget.onCategoryTap != null)
                            TextButton(
                              onPressed: widget.onCategoryTap,
                              child: const Text('Categories'),
                            ),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    sliver: SliverGrid(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final manga = mangas[index];
                          final heroTag = 'foryou-${manga.id}-$index';
                          return _MangaGridCard(
                            manga: manga,
                            heroTag: heroTag,
                            onTap: () => _openDetail(manga, heroTag),
                          );
                        },
                        childCount: mangas.length,
                      ),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 16,
                        childAspectRatio: 0.60,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HomeTopBar extends StatelessWidget {
  const _HomeTopBar({
    required this.onSearchTap,
    this.onNotificationTap,
    this.onCreatorStudioTap,
  });

  final VoidCallback onSearchTap;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onCreatorStudioTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
      child: Row(
        children: [
          const FlipLeafBrand(fontSize: 22, emblemSize: 28),
          const Spacer(),
          if (onCreatorStudioTap != null)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: TextButton.icon(
                onPressed: onCreatorStudioTap,
                icon: const Icon(
                  Icons.add_box_outlined,
                  size: 17,
                  color: AppColors.accent,
                ),
                label: const Text(
                  'Studio',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: TextButton.styleFrom(
                  backgroundColor: AppColors.surface,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 34),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          IconButton(
            onPressed: onSearchTap,
            icon: const Icon(Icons.search_rounded, color: AppColors.textPrimary),
            tooltip: 'Search',
          ),
          IconButton(
            onPressed: onNotificationTap,
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: AppColors.textPrimary,
            ),
            tooltip: 'Updates',
          ),
        ],
      ),
    );
  }
}

class _CreatorStudioHomeBanner extends StatelessWidget {
  const _CreatorStudioHomeBanner({
    required this.isCreator,
    required this.onTap,
  });

  final bool isCreator;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.accentMuted,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.edit_note_rounded,
                  color: AppColors.accent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Creator Studio',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isCreator
                          ? 'Manage your series and upload PDF chapters'
                          : 'Publish your own manga series on Flip·Leaf',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: AppColors.textMuted,
                size: 15,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.topPadding = 0});

  final String title;
  final double topPadding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, topPadding, 20, 12),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            color: AppColors.textSecondary,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text(
              'Retry',
              style: TextStyle(
                color: AppColors.accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroCarousel extends StatelessWidget {
  const _HeroCarousel({
    required this.mangas,
    required this.pageController,
    required this.featuredIndex,
    required this.onTapManga,
  });

  final List<MangaModel> mangas;
  final PageController pageController;
  final ValueNotifier<int> featuredIndex;
  final void Function(MangaModel manga, String heroTag) onTapManga;

  @override
  Widget build(BuildContext context) {
    final featured = mangas.take(5).toList();

    return Column(
      children: [
        SizedBox(
          height: 310,
          child: PageView.builder(
            controller: pageController,
            itemCount: featured.length,
            onPageChanged: (i) => featuredIndex.value = i,
            itemBuilder: (context, index) {
              final manga = featured[index];
              final heroTag = 'featured-${manga.id}-$index';
              final subtitle = manga.subtitleLabel;
              final tag = (manga.status ?? 'FEATURED').toUpperCase();

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: GestureDetector(
                  onTap: () => onTapManga(manga, heroTag),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Hero(
                          tag: heroTag,
                          child: MangaCoverImage(
                            title: manga.title,
                            imageUrl: manga.coverImageUrl,
                          ),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                AppColors.background.withValues(alpha: 0.22),
                                AppColors.background.withValues(alpha: 0.95),
                              ],
                              stops: const [0.22, 0.55, 1.0],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 20,
                          right: 20,
                          bottom: 20,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tag,
                                style: const TextStyle(
                                  color: AppColors.accent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.9,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                manga.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 27,
                                  fontWeight: FontWeight.w800,
                                  height: 1.1,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 14),
                              SizedBox(
                                height: 42,
                                child: ElevatedButton.icon(
                                  onPressed: () => onTapManga(manga, heroTag),
                                  icon: const Icon(
                                    Icons.play_arrow_rounded,
                                    size: 20,
                                  ),
                                  label: const Text('Read now'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.accent,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        ValueListenableBuilder<int>(
          valueListenable: featuredIndex,
          builder: (context, activeIndex, _) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(featured.length, (i) {
                final active = i == activeIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  height: 5,
                  width: active ? 18 : 5,
                  decoration: BoxDecoration(
                    color: active ? AppColors.accent : AppColors.border,
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            );
          },
        ),
      ],
    );
  }
}

class _ContinueReadingCard extends StatelessWidget {
  const _ContinueReadingCard({
    required this.title,
    required this.subtitle,
    required this.coverImageUrl,
    required this.progress,
    required this.heroTag,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String? coverImageUrl;
  final double? progress;
  final String heroTag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 268,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Hero(
              tag: heroTag,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 58,
                  height: 84,
                  child: MangaCoverImage(
                    title: title,
                    imageUrl: coverImageUrl,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  if (progress != null) ...[
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 4,
                        backgroundColor: AppColors.border,
                        valueColor: const AlwaysStoppedAnimation(
                          AppColors.accent,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: AppColors.accentMuted,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.play_arrow_rounded,
                color: AppColors.accent,
                size: 19,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MangaGridCard extends StatelessWidget {
  const _MangaGridCard({
    required this.manga,
    required this.heroTag,
    required this.onTap,
  });

  final MangaModel manga;
  final String heroTag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final subtitle = manga.subtitleLabel;
    final status = manga.status?.trim();

    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: heroTag,
                    child: MangaCoverImage(
                      title: manga.title,
                      imageUrl: manga.coverImageUrl,
                    ),
                  ),
                  if (status != null && status.isNotEmpty)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.68),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          status,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  if (manga.rating != null)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.68),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              color: AppColors.warning,
                              size: 13,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              manga.rating!.toStringAsFixed(1),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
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
          const SizedBox(height: 8),
          Text(
            manga.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
