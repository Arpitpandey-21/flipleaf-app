import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:emanga_app/Manga/reader_screen.dart';
import 'package:emanga_app/Model/chapter_model.dart';
import 'package:emanga_app/Model/manga_model.dart';
import 'package:emanga_app/Model/payment_models.dart';
import 'package:emanga_app/Profile/login.dart';
import 'package:emanga_app/Widgets/unlock_manga_sheet.dart';
import 'package:emanga_app/core/app_theme.dart';
import 'package:emanga_app/core/cover_art.dart';
import 'package:emanga_app/services/api_client.dart';
import 'package:emanga_app/services/library_store.dart';
import 'package:emanga_app/services/manga_service.dart';
import 'package:emanga_app/services/payment_service.dart';
import 'package:emanga_app/services/session_controller.dart';

class MangaDetailScreen extends StatefulWidget {
  const MangaDetailScreen({
    super.key,
    this.mangaId,
    required this.title,
    required this.genre,
    required this.heroTag,
    this.coverImageUrl,
  });

  final int? mangaId;
  final String title;
  final String genre;
  final String heroTag;
  final String? coverImageUrl;

  @override
  State<MangaDetailScreen> createState() => _MangaDetailScreenState();
}

class _MangaDetailScreenState extends State<MangaDetailScreen> {
  final MangaService _mangaService = MangaService();
  final PaymentService _paymentService = PaymentService();
  final LibraryStore _library = LibraryStore.instance;
  final SessionController _session = SessionController.instance;

  List<ChapterModel> _chapters = [];
  MangaPaymentStatus? _paymentStatus;
  bool _isLoading = true;
  bool _expandSynopsis = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _library.init();
    _session.init();
    _loadChaptersAndAccess();
  }

  Future<void> _loadChaptersAndAccess() async {
    final id = widget.mangaId;
    if (id == null || id <= 0) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Chapters are unavailable for this preview item.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final statusFuture = _paymentService
        .fetchStatus(id)
        .then<MangaPaymentStatus?>((value) => value)
        .catchError((_) => null);

    try {
      final results = await Future.wait([
        _mangaService.fetchChapters(id),
        statusFuture,
      ]);

      final list = results[0] as List<ChapterModel>;
      list.sort((a, b) => a.chapterNumber.compareTo(b.chapterNumber));
      final status = results[1] as MangaPaymentStatus?;

      if (!mounted) return;
      setState(() {
        _chapters = list;
        _paymentStatus = status;
        _isLoading = false;
      });
    } catch (e) {
      final status = await statusFuture;
      if (!mounted) return;
      setState(() {
        _paymentStatus = status;
        _isLoading = false;
        _errorMessage = ApiClient.formatError(e);
      });
      debugPrint('CHAPTER FETCH ERROR: $e');
    }
  }

  Future<void> _refreshPaymentStatus() async {
    final id = widget.mangaId;
    if (id == null || id <= 0) return;
    try {
      final status = await _paymentService.fetchStatus(id);
      if (!mounted) return;
      setState(() => _paymentStatus = status);
    } catch (_) {}
  }

  bool _requiresLogin(ChapterModel chapter) {
    return !_session.isLoggedIn &&
        chapter.chapterNumber > MangaPaymentStatus.guestFreeChapterLimit;
  }

  bool _requiresPayment(ChapterModel chapter) {
    final status = _paymentStatus;
    if (status == null) return false;
    return status.requiresPaymentForChapter(
      chapter.chapterNumber,
      isLoggedIn: _session.isLoggedIn,
    );
  }

  Future<bool> _ensureChapterAccess(ChapterModel chapter) async {
    final id = widget.mangaId;
    if (id == null || id <= 0) return false;

    if (_requiresLogin(chapter)) {
      final signedIn = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
      if (signedIn != true || !mounted) return false;
      await _session.refresh();
      await _refreshPaymentStatus();
      if (!mounted) return false;
    }

    if (_requiresPayment(chapter)) {
      final status = _paymentStatus!;
      final unlocked = await showUnlockMangaSheet(
        context,
        mangaId: id,
        mangaTitle: widget.title,
        initialStatus: status,
      );
      if (!mounted) return false;

      await _refreshPaymentStatus();
      if (!unlocked || !mounted) return false;

      setState(() {
        _paymentStatus = (_paymentStatus ?? status).copyWith(
          unlocked: true,
          pending: false,
        );
      });
    }

    return true;
  }

  Future<void> _toggleBookmark() async {
    HapticFeedback.selectionClick();
    final manga = MangaModel(
      id: widget.mangaId ?? 0,
      title: widget.title,
      description: widget.genre,
      genre: widget.genre,
      coverImageUrl: widget.coverImageUrl,
      chapterCount: _chapters.isNotEmpty ? _chapters.length : null,
    );
    final saved = await _library.toggleSaved(manga);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved ? 'Added to My Shelf' : 'Removed from My Shelf',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _handleChapterDownload(ChapterModel chapter) async {
    final id = widget.mangaId;
    if (id == null || id <= 0) return;

    HapticFeedback.lightImpact();

    if (_library.isDownloaded(chapter.id)) {
      final remove = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          title: const Text(
            'Remove download?',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Text(
            'Chapter ${chapter.chapterNumber} will be removed from device downloads.',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text(
                'Keep',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text(
                'Remove',
                style: TextStyle(
                  color: AppColors.danger,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
      if (remove == true) {
        await _library.removeDownload(chapter.id);
      }
      return;
    }

    final allowed = await _ensureChapterAccess(chapter);
    if (!allowed || !mounted) return;

    try {
      await _library.downloadChapter(
        mangaId: id,
        mangaTitle: widget.title,
        mangaGenre: widget.genre,
        coverImageUrl: widget.coverImageUrl,
        chapterId: chapter.id,
        chapterNumber: chapter.chapterNumber,
        chapterTitle: chapter.title,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Ch. ${chapter.chapterNumber} saved to My Shelf → Downloads',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<void> _downloadFirstAvailable() async {
    if (_chapters.isEmpty) return;
    for (final ch in _chapters) {
      if (!_library.isDownloaded(ch.id) && !_library.isDownloading(ch.id)) {
        await _handleChapterDownload(ch);
        return;
      }
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All chapters are already downloaded.')),
    );
  }

  Future<void> _openReader(ChapterModel chapter) async {
    final id = widget.mangaId;
    if (id == null || id <= 0) return;

    HapticFeedback.lightImpact();

    final downloaded = _library.getDownloadedChapter(chapter.id);
    if (downloaded == null) {
      final allowed = await _ensureChapterAccess(chapter);
      if (!allowed || !mounted) return;
    }

    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ReaderScreen(
          mangaId: id,
          chapterId: chapter.id,
          chapterTitle: 'Ch. ${chapter.chapterNumber} • ${chapter.title}',
          mangaTitle: widget.title,
          mangaGenre: widget.genre,
          coverImageUrl: widget.coverImageUrl,
          chapterNumber: chapter.chapterNumber,
          rawChapterTitle: chapter.title,
          localFilePath: downloaded?.localFilePath,
          chapters: _chapters,
          paymentStatus: _paymentStatus,
        ),
      ),
    );
    if (result == true && mounted) {
      _refreshPaymentStatus();
    }
  }

  ChapterModel? _findResumeChapter(ReadingHistoryEntry? entry) {
    if (entry == null || _chapters.isEmpty) return null;
    for (final chapter in _chapters) {
      if (chapter.id == entry.chapterId) return chapter;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final synopsisText = widget.genre.trim().isNotEmpty
        ? widget.genre.trim()
        : 'No description available for this series yet.';

    return AnimatedBuilder(
      animation: Listenable.merge([_library, _session]),
      builder: (context, _) {
        final isBookmarked = _library.isSaved(
          mangaId: widget.mangaId,
          title: widget.title,
        );
        ReadingHistoryEntry? historyEntry;
        for (final entry in _library.history) {
          if (entry.mangaId == widget.mangaId) {
            historyEntry = entry;
            break;
          }
        }
        final resumeChapter = _findResumeChapter(historyEntry);
        final primaryChapter =
            resumeChapter ?? (_chapters.isNotEmpty ? _chapters.first : null);
        final downloadedCount =
            _chapters.where((c) => _library.isDownloaded(c.id)).length;
        final isUnlocked = _paymentStatus?.unlocked == true;
        final isPending = !isUnlocked && (_paymentStatus?.pending == true);

        return Scaffold(
          backgroundColor: AppColors.background,
          body: RefreshIndicator(
            onRefresh: _loadChaptersAndAccess,
            color: AppColors.accent,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                // Header Banner + Cover
                SliverToBoxAdapter(
                  child: Stack(
                    children: [
                      SizedBox(
                        height: 300,
                        width: double.infinity,
                        child: MangaCoverImage(
                          title: widget.title,
                          imageUrl: widget.coverImageUrl,
                        ),
                      ),
                      Container(
                        height: 300,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.45),
                              AppColors.background.withValues(alpha: 0.85),
                              AppColors.background,
                            ],
                            stops: const [0.0, 0.65, 1.0],
                          ),
                        ),
                      ),
                      SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              IconButton(
                                onPressed: () => Navigator.of(context).pop(),
                                style: IconButton.styleFrom(
                                  backgroundColor:
                                      Colors.black.withValues(alpha: 0.5),
                                ),
                                icon: const Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(height: 56),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Hero(
                                    tag: widget.heroTag,
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: SizedBox(
                                        width: 105,
                                        height: 150,
                                        child: MangaCoverImage(
                                          title: widget.title,
                                          imageUrl: widget.coverImageUrl,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          widget.title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: AppColors.textPrimary,
                                            fontSize: 24,
                                            fontWeight: FontWeight.w800,
                                            height: 1.15,
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 6,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 9,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppColors.accentMuted,
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: const Text(
                                                'Flip·Leaf',
                                                style: TextStyle(
                                                  color: AppColors.accent,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            if (isUnlocked)
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.success
                                                      .withValues(alpha: 0.16),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: const Text(
                                                  'Unlocked',
                                                  style: TextStyle(
                                                    color: AppColors.success,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              )
                                            else if (isPending)
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.warning
                                                      .withValues(alpha: 0.16),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: const Text(
                                                  'Pending',
                                                  style: TextStyle(
                                                    color: AppColors.warning,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                            Text(
                                              _isLoading
                                                  ? 'Loading chapters...'
                                                  : '${_chapters.length} chapters',
                                              style: const TextStyle(
                                                color: AppColors.textSecondary,
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            if (downloadedCount > 0)
                                              Text(
                                                '• $downloadedCount downloaded',
                                                style: const TextStyle(
                                                  color: AppColors.success,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Action Row: Read CTA + Download + Bookmark
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: ElevatedButton.icon(
                              onPressed: primaryChapter != null
                                  ? () => _openReader(primaryChapter)
                                  : null,
                              icon:
                                  const Icon(Icons.play_arrow_rounded, size: 22),
                              label: Text(
                                primaryChapter == null
                                    ? 'No chapters available'
                                    : resumeChapter != null
                                        ? 'Resume Ch. ${resumeChapter.chapterNumber}'
                                        : 'Read Ch. ${primaryChapter.chapterNumber}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.accent,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: AppColors.surface,
                                disabledForegroundColor:
                                    AppColors.textSecondary,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          height: 48,
                          width: 48,
                          child: OutlinedButton(
                            onPressed: _chapters.isNotEmpty
                                ? _downloadFirstAvailable
                                : null,
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.zero,
                              backgroundColor: AppColors.surface,
                              side: const BorderSide(color: AppColors.border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Icon(
                              Icons.download_rounded,
                              color: _chapters.isNotEmpty
                                  ? AppColors.textPrimary
                                  : AppColors.textMuted,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          height: 48,
                          width: 48,
                          child: OutlinedButton(
                            onPressed: _toggleBookmark,
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.zero,
                              backgroundColor: isBookmarked
                                  ? AppColors.accentMuted
                                  : AppColors.surface,
                              side: BorderSide(
                                color: isBookmarked
                                    ? AppColors.accent.withValues(alpha: 0.6)
                                    : AppColors.border,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Icon(
                              isBookmarked
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              color: isBookmarked
                                  ? AppColors.accent
                                  : AppColors.textPrimary,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Synopsis
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Synopsis',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          synopsisText,
                          maxLines: _expandSynopsis ? null : 3,
                          overflow: _expandSynopsis
                              ? TextOverflow.visible
                              : TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13.5,
                            height: 1.5,
                          ),
                        ),
                        if (synopsisText.length > 110)
                          GestureDetector(
                            onTap: () => setState(
                              () => _expandSynopsis = !_expandSynopsis,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                _expandSynopsis ? 'Show less' : 'Read more',
                                style: const TextStyle(
                                  color: AppColors.accent,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // Chapters Header
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Chapters',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${_chapters.length} total',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Chapters List
                if (_isLoading)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.accent,
                        ),
                      ),
                    ),
                  )
                else if (_errorMessage != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _loadChaptersAndAccess,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else if (_chapters.isEmpty)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Text(
                          'No chapters have been published yet.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final chapter = _chapters[index];
                          final isCurrent =
                              historyEntry?.chapterId == chapter.id;
                          final isDownloaded =
                              _library.isDownloaded(chapter.id);
                          final progress =
                              _library.activeDownloadProgress(chapter.id);
                          final needsLogin = _requiresLogin(chapter);
                          final needsPayment = _requiresPayment(chapter);
                          final isLocked = !isDownloaded &&
                              (needsLogin || needsPayment);
                          final chapterPending =
                              needsPayment && (_paymentStatus?.pending == true);

                          final subtitleText = isDownloaded
                              ? 'Downloaded'
                              : chapterPending
                                  ? 'Verification pending'
                                  : needsPayment
                                      ? 'Series Pass • ₹${_paymentStatus!.unlockPriceInr}'
                                      : needsLogin
                                          ? 'Sign in to read'
                                          : isCurrent
                                              ? 'Last read • Chapter ${chapter.chapterNumber}'
                                              : 'Chapter ${chapter.chapterNumber}';

                          final subtitleColor = isDownloaded
                              ? AppColors.success
                              : chapterPending
                                  ? AppColors.warning
                                  : isLocked
                                      ? AppColors.textSecondary
                                      : isCurrent
                                          ? AppColors.accent
                                          : AppColors.textSecondary;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => _openReader(chapter),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: isCurrent
                                      ? Border.all(
                                          color: AppColors.accent
                                              .withValues(alpha: 0.45),
                                        )
                                      : null,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 38,
                                      height: 38,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: isCurrent
                                            ? AppColors.accentMuted
                                            : AppColors.background,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '${chapter.chapterNumber}',
                                        style: TextStyle(
                                          color: isCurrent
                                              ? AppColors.accent
                                              : isLocked
                                                  ? AppColors.textSecondary
                                                  : AppColors.textPrimary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            chapter.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: isLocked
                                                  ? AppColors.textSecondary
                                                  : AppColors.textPrimary,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            subtitleText,
                                            style: TextStyle(
                                              color: subtitleColor,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (isLocked)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                        child: Icon(
                                          chapterPending
                                              ? Icons.hourglass_top_rounded
                                              : Icons.lock_outline_rounded,
                                          color: chapterPending
                                              ? AppColors.warning
                                              : needsPayment
                                                  ? AppColors.accent
                                                  : AppColors.textSecondary,
                                          size: 19,
                                        ),
                                      )
                                    else if (progress != null)
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(right: 6),
                                        child: SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            value:
                                                progress > 0 ? progress : null,
                                            strokeWidth: 2.3,
                                            color: AppColors.accent,
                                          ),
                                        ),
                                      )
                                    else
                                      IconButton(
                                        onPressed: () =>
                                            _handleChapterDownload(chapter),
                                        icon: Icon(
                                          isDownloaded
                                              ? Icons.download_done_rounded
                                              : Icons
                                                  .download_for_offline_outlined,
                                          color: isDownloaded
                                              ? AppColors.success
                                              : AppColors.textSecondary,
                                          size: 21,
                                        ),
                                        tooltip: isDownloaded
                                            ? 'Downloaded'
                                            : 'Download chapter',
                                      ),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      color: AppColors.textMuted,
                                      size: 20,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                        childCount: _chapters.length,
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
