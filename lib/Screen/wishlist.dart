import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:emanga_app/Manga/manga_detail.dart';
import 'package:emanga_app/Manga/reader_screen.dart';
import 'package:emanga_app/Model/manga_model.dart';
import 'package:emanga_app/core/app_theme.dart';
import 'package:emanga_app/core/cover_art.dart';
import 'package:emanga_app/services/library_store.dart';

class Wishlist extends StatefulWidget {
  const Wishlist({
    super.key,
    this.onExploreTap,
    this.tabIndexNotifier,
  });

  final VoidCallback? onExploreTap;
  final ValueNotifier<int>? tabIndexNotifier;

  @override
  State<Wishlist> createState() => _WishlistState();
}

class _WishlistState extends State<Wishlist> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final LibraryStore _library = LibraryStore.instance;

  @override
  void initState() {
    super.initState();
    final initialTab = widget.tabIndexNotifier?.value ?? 0;
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: initialTab.clamp(0, 2),
    );
    widget.tabIndexNotifier?.addListener(_onExternalTabChange);
    _library.init();
  }

  void _onExternalTabChange() {
    final target = widget.tabIndexNotifier?.value ?? 0;
    if (target >= 0 && target < 3 && _tabController.index != target) {
      _tabController.animateTo(target);
    }
  }

  @override
  void dispose() {
    widget.tabIndexNotifier?.removeListener(_onExternalTabChange);
    _tabController.dispose();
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

  void _openOfflineReader(DownloadedChapterEntry entry) {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReaderScreen(
          mangaId: entry.mangaId,
          chapterId: entry.chapterId,
          chapterTitle: 'Ch. ${entry.chapterNumber} • ${entry.chapterTitle}',
          mangaTitle: entry.mangaTitle,
          mangaGenre: entry.mangaGenre,
          coverImageUrl: entry.coverImageUrl,
          chapterNumber: entry.chapterNumber,
          rawChapterTitle: entry.chapterTitle,
          localFilePath: entry.localFilePath,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _library,
      builder: (context, _) {
        final saved = _library.savedManga;
        final history = _library.history;
        final downloads = _library.downloads;

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 14, 20, 12),
                  child: Text(
                    'My Shelf',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      indicator: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      indicatorSize: TabBarIndicatorSize.tab,
                      dividerColor: Colors.transparent,
                      labelColor: Colors.white,
                      unselectedLabelColor: AppColors.textSecondary,
                      labelStyle: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                      unselectedLabelStyle: const TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                      ),
                      tabs: [
                        Tab(
                          text:
                              saved.isEmpty ? 'Saved' : 'Saved (${saved.length})',
                        ),
                        Tab(
                          text: history.isEmpty
                              ? 'History'
                              : 'History (${history.length})',
                        ),
                        Tab(
                          text: downloads.isEmpty
                              ? 'Downloads'
                              : 'Downloads (${downloads.length})',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      saved.isEmpty
                          ? _emptyState(
                              icon: Icons.favorite_border_rounded,
                              title: 'Your shelf is waiting',
                              subtitle:
                                  'Tap the heart on any series to collect your favorites here.',
                            )
                          : _buildSavedGrid(saved),
                      history.isEmpty
                          ? _emptyState(
                              icon: Icons.history_rounded,
                              title: 'No chapters read yet',
                              subtitle:
                                  'Chapters you open appear here so you can jump right back in.',
                            )
                          : _buildHistoryList(history),
                      downloads.isEmpty
                          ? _emptyState(
                              icon: Icons.download_rounded,
                              title: 'No offline chapters yet',
                              subtitle:
                                  'Tap the download icon on any chapter to read anytime without internet.',
                            )
                          : _buildDownloadsList(downloads),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSavedGrid(List<MangaModel> saved) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      itemCount: saved.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 12,
        mainAxisSpacing: 16,
        childAspectRatio: 0.57,
      ),
      itemBuilder: (context, index) {
        final item = saved[index];
        final heroTag = 'saved-${item.id}-$index';
        return GestureDetector(
          onTap: () => _openDetail(item, heroTag),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Hero(
                  tag: heroTag,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: MangaCoverImage(
                      title: item.title,
                      imageUrl: item.coverImageUrl,
                    ),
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
    );
  }

  Widget _buildHistoryList(List<ReadingHistoryEntry> history) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
      itemCount: history.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: _library.clearHistory,
                icon: const Icon(Icons.delete_outline_rounded, size: 17),
                label: const Text('Clear history'),
              ),
            ],
          );
        }

        final entry = history[index - 1];
        return InkWell(
          onTap: () => _openHistoryReader(entry),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 48,
                    height: 68,
                    child: MangaCoverImage(
                      title: entry.title,
                      imageUrl: entry.coverImageUrl,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.title,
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
                        entry.progressLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: entry.progress,
                          minHeight: 3.5,
                          backgroundColor: AppColors.border,
                          valueColor: const AlwaysStoppedAnimation(
                            AppColors.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(
                  Icons.play_circle_outline_rounded,
                  color: AppColors.accent,
                  size: 24,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDownloadsList(List<DownloadedChapterEntry> downloads) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
      itemCount: downloads.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${downloads.length} offline chapter${downloads.length == 1 ? '' : 's'}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              TextButton.icon(
                onPressed: _library.clearDownloads,
                icon: const Icon(Icons.delete_outline_rounded, size: 17),
                label: const Text('Remove all'),
              ),
            ],
          );
        }

        final entry = downloads[index - 1];
        return InkWell(
          onTap: () => _openOfflineReader(entry),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 48,
                    height: 68,
                    child: MangaCoverImage(
                      title: entry.mangaTitle,
                      imageUrl: entry.coverImageUrl,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.mangaTitle,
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
                        'Ch. ${entry.chapterNumber} • ${entry.chapterTitle}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Downloaded • ${entry.sizeLabel}',
                        style: const TextStyle(
                          color: AppColors.success,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => _library.removeDownload(entry.chapterId),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.textSecondary,
                    size: 20,
                  ),
                  tooltip: 'Remove download',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: AppColors.accent.withValues(alpha: 0.9),
                size: 36,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
            if (widget.onExploreTap != null) ...[
              const SizedBox(height: 22),
              SizedBox(
                height: 44,
                child: ElevatedButton(
                  onPressed: widget.onExploreTap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Browse categories'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
