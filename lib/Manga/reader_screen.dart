import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import 'package:emanga_app/Model/chapter_model.dart';
import 'package:emanga_app/Model/payment_models.dart';
import 'package:emanga_app/Profile/login.dart';
import 'package:emanga_app/Widgets/unlock_manga_sheet.dart';
import 'package:emanga_app/core/app_theme.dart';
import 'package:emanga_app/services/api_client.dart';
import 'package:emanga_app/services/library_store.dart';
import 'package:emanga_app/services/payment_service.dart';

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({
    super.key,
    required this.mangaId,
    required this.chapterId,
    required this.chapterTitle,
    this.mangaTitle,
    this.mangaGenre,
    this.coverImageUrl,
    this.chapterNumber,
    this.rawChapterTitle,
    this.localFilePath,
    this.chapters,
    this.paymentStatus,
  });

  final int mangaId;
  final int chapterId;
  final String chapterTitle;
  final String? mangaTitle;
  final String? mangaGenre;
  final String? coverImageUrl;
  final int? chapterNumber;
  final String? rawChapterTitle;
  final String? localFilePath;
  final List<ChapterModel>? chapters;
  final MangaPaymentStatus? paymentStatus;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  final ApiClient _apiClient = ApiClient();
  final LibraryStore _library = LibraryStore.instance;
  final PaymentService _paymentService = PaymentService();
  final PdfViewerController _pdfController = PdfViewerController();

  late int _activeChapterId;
  late int _activeChapterNumber;
  late String _activeChapterTitle;
  late String _activeRawChapterTitle;
  MangaPaymentStatus? _paymentStatus;

  String? _token;
  String? _resolvedLocalPath;
  bool _isCheckingSource = true;
  bool _isFullScreen = false;
  bool _isDocumentReady = false;
  bool _didStatusChange = false;
  String? _loadError;
  double _lastScrollOffset = 0;

  int _currentPage = 1;
  int _totalPages = 0;

  @override
  void initState() {
    super.initState();
    _activeChapterId = widget.chapterId;
    _activeChapterNumber = widget.chapterNumber ?? 1;
    _activeChapterTitle = widget.chapterTitle;
    _activeRawChapterTitle = widget.rawChapterTitle ?? widget.chapterTitle;
    _paymentStatus = widget.paymentStatus;

    _initReaderSource(initialLocalPath: widget.localFilePath);
    _pdfController.addListener(_onPdfScroll);
  }

  Future<void> _initReaderSource({String? initialLocalPath}) async {
    setState(() {
      _isCheckingSource = true;
      _loadError = null;
      _isDocumentReady = false;
      _currentPage = 1;
      _totalPages = 0;
    });

    await _library.init();

    String? localPath = initialLocalPath ??
        _library.getDownloadedChapter(_activeChapterId)?.localFilePath;
    if (!kIsWeb && localPath != null && localPath.isNotEmpty) {
      if (!await File(localPath).exists()) {
        localPath = null;
      }
    } else {
      localPath = null;
    }

    final token = await _apiClient.getToken();
    if (!mounted) return;
    setState(() {
      _resolvedLocalPath = localPath;
      _token = token;
      _isCheckingSource = false;
    });
  }

  void _onPdfScroll() {
    if (!_library.autoHideReaderChrome) return;
    final currentOffset = _pdfController.scrollOffset.dy;

    if (currentOffset > _lastScrollOffset + 15 && !_isFullScreen) {
      _setFullScreen(true);
    } else if (currentOffset < _lastScrollOffset - 30 && _isFullScreen) {
      _setFullScreen(false);
    }

    _lastScrollOffset = currentOffset;
  }

  void _setFullScreen(bool enable) {
    if (_isFullScreen == enable) return;
    setState(() => _isFullScreen = enable);

    if (enable) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  void _recordProgress() {
    final title = widget.mangaTitle?.trim();
    if (title == null || title.isEmpty) return;

    _library.recordReadingProgress(
      mangaId: widget.mangaId,
      title: title,
      genre: widget.mangaGenre ?? 'Manga',
      coverImageUrl: widget.coverImageUrl,
      chapterId: _activeChapterId,
      chapterNumber: _activeChapterNumber,
      chapterTitle: _activeRawChapterTitle,
      currentPage: _currentPage,
      totalPages: _totalPages,
    );
  }

  Future<void> _openLogin() async {
    final signedIn = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
    if (signedIn == true && mounted) {
      await _refreshPaymentStatus();
      await _initReaderSource();
    }
  }

  Future<MangaPaymentStatus?> _refreshPaymentStatus() async {
    try {
      final status = await _paymentService.fetchStatus(widget.mangaId);
      if (mounted) setState(() => _paymentStatus = status);
      return status;
    } catch (_) {
      return _paymentStatus;
    }
  }

  Future<void> _handlePaymentRequired({int? failedChapterNumber}) async {
    final hasToken = _token != null && _token!.isNotEmpty;
    if (!hasToken) {
      await _openLogin();
      return;
    }

    final status = await _refreshPaymentStatus();
    if (!mounted) return;

    if (status == null) {
      setState(() {
        _loadError = 'Unable to load unlock status. Please try again.';
      });
      return;
    }

    if (status.unlocked) {
      _didStatusChange = true;
      await _initReaderSource();
      return;
    }

    final unlocked = await showUnlockMangaSheet(
      context,
      mangaId: widget.mangaId,
      mangaTitle: widget.mangaTitle ?? 'Series Pass',
      initialStatus: status,
    );

    if (!mounted) return;
    _didStatusChange = true;
    await _refreshPaymentStatus();
    if (!mounted) return;

    if (unlocked) {
      setState(() {
        _paymentStatus = (_paymentStatus ?? status).copyWith(
          unlocked: true,
          pending: false,
        );
      });
      await _initReaderSource();
    } else if (failedChapterNumber != null) {
      setState(() {
        _loadError = (_paymentStatus?.pending == true)
            ? 'Payment verification is pending for this series.'
            : 'Unlock Chapter ${status.freeChapterLimit + 1}+ for ₹${status.unlockPriceInr} to continue reading.';
      });
    }
  }

  ChapterModel? get _nextChapter {
    final list = widget.chapters;
    if (list == null || list.isEmpty) return null;
    final idx = list.indexWhere((c) => c.id == _activeChapterId);
    if (idx < 0 || idx + 1 >= list.length) return null;
    return list[idx + 1];
  }

  Future<void> _goToNextChapter() async {
    final next = _nextChapter;
    if (next == null) return;

    HapticFeedback.lightImpact();

    final downloaded = _library.getDownloadedChapter(next.id);
    if (downloaded == null) {
      final hasToken = _token != null && _token!.isNotEmpty;
      if (!hasToken &&
          next.chapterNumber > MangaPaymentStatus.guestFreeChapterLimit) {
        final signedIn = await Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => const LoginPage()),
        );
        if (signedIn != true || !mounted) return;
        _token = await _apiClient.getToken();
        await _refreshPaymentStatus();
      }

      final status = _paymentStatus ?? await _refreshPaymentStatus();
      if (!mounted) return;

      if (status != null &&
          !status.unlocked &&
          next.chapterNumber > status.freeChapterLimit) {
        final unlocked = await showUnlockMangaSheet(
          context,
          mangaId: widget.mangaId,
          mangaTitle: widget.mangaTitle ?? 'Series Pass',
          initialStatus: status,
        );
        if (!mounted) return;
        _didStatusChange = true;
        await _refreshPaymentStatus();
        if (!unlocked || !mounted) return;
        setState(() {
          _paymentStatus = (_paymentStatus ?? status).copyWith(
            unlocked: true,
            pending: false,
          );
        });
      }
    }

    if (!mounted) return;
    setState(() {
      _activeChapterId = next.id;
      _activeChapterNumber = next.chapterNumber;
      _activeChapterTitle = 'Ch. ${next.chapterNumber} • ${next.title}';
      _activeRawChapterTitle = next.title;
    });

    await _initReaderSource(initialLocalPath: downloaded?.localFilePath);
  }

  void _onViewerLoadFailed(PdfDocumentLoadFailedDetails details) {
    if (!mounted) return;
    final desc = details.description.toLowerCase();

    if (desc.contains('402') || desc.contains('payment')) {
      setState(() => _isDocumentReady = true);
      _handlePaymentRequired(failedChapterNumber: _activeChapterNumber);
      return;
    }

    if (desc.contains('401') || desc.contains('unauthorized')) {
      setState(() {
        _isDocumentReady = true;
        _token = null;
      });
      return;
    }

    setState(() {
      _isDocumentReady = true;
      _loadError = details.description.isNotEmpty
          ? details.description
          : 'Could not load this chapter PDF.';
    });
  }

  @override
  void dispose() {
    _pdfController.removeListener(_onPdfScroll);
    _pdfController.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pdfUrl =
        '${ApiClient.baseUrl}/api/v1/manga/${widget.mangaId}/chapters/$_activeChapterId/pdf';
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final isOfflineMode = _resolvedLocalPath != null;
    final hasToken = _token != null && _token!.isNotEmpty;
    final isGuestFreeChapter =
        _activeChapterNumber <= MangaAccessStatusConstants.guestFreeChapterLimit;
    final canRenderViewer =
        isOfflineMode || hasToken || isGuestFreeChapter;
    final nextChapter = _nextChapter;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_didStatusChange);
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0A0C),
        body: Stack(
          children: [
            if (_isCheckingSource)
              const Center(
                child: CircularProgressIndicator(
                  color: AppColors.accent,
                  strokeWidth: 3,
                ),
              )
            else if (!canRenderViewer)
              _AuthRequiredOverlay(
                chapterTitle: _activeChapterTitle,
                onSignIn: _openLogin,
                onBack: () => Navigator.of(context).pop(_didStatusChange),
              )
            else if (_loadError != null)
              _ReaderErrorOverlay(
                message: _loadError!,
                onRetry: () => _initReaderSource(),
                onBack: () => Navigator.of(context).pop(_didStatusChange),
              )
            else
              Positioned.fill(
                child: isOfflineMode
                    ? SfPdfViewer.file(
                        File(_resolvedLocalPath!),
                        key: ValueKey('file-$_activeChapterId'),
                        controller: _pdfController,
                        pageSpacing: 0,
                        canShowScrollHead: false,
                        canShowScrollStatus: false,
                        canShowPaginationDialog: false,
                        canShowPageLoadingIndicator: false,
                        enableTextSelection: false,
                        onDocumentLoaded: (details) {
                          if (!mounted) return;
                          setState(() {
                            _totalPages = details.document.pages.count;
                            _isDocumentReady = true;
                          });
                          _recordProgress();
                        },
                        onPageChanged: (details) {
                          if (!mounted) return;
                          setState(() => _currentPage = details.newPageNumber);
                          _recordProgress();
                        },
                        onTap: (_) => _setFullScreen(!_isFullScreen),
                        onDocumentLoadFailed: _onViewerLoadFailed,
                      )
                    : SfPdfViewer.network(
                        pdfUrl,
                        key: ValueKey('net-$_activeChapterId-$hasToken'),
                        controller: _pdfController,
                        headers: hasToken
                            ? {'Authorization': 'Bearer $_token'}
                            : null,
                        pageSpacing: 0,
                        canShowScrollHead: false,
                        canShowScrollStatus: false,
                        canShowPaginationDialog: false,
                        canShowPageLoadingIndicator: false,
                        enableTextSelection: false,
                        onDocumentLoaded: (details) {
                          if (!mounted) return;
                          setState(() {
                            _totalPages = details.document.pages.count;
                            _isDocumentReady = true;
                          });
                          _recordProgress();
                        },
                        onPageChanged: (details) {
                          if (!mounted) return;
                          setState(() => _currentPage = details.newPageNumber);
                          _recordProgress();
                        },
                        onTap: (_) => _setFullScreen(!_isFullScreen),
                        onDocumentLoadFailed: _onViewerLoadFailed,
                      ),
              ),

            if (canRenderViewer &&
                !_isCheckingSource &&
                !_isDocumentReady &&
                _loadError == null)
              Positioned.fill(
                child: Container(
                  color: const Color(0xFF0A0A0C),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(
                        width: 34,
                        height: 34,
                        child: CircularProgressIndicator(
                          color: AppColors.accent,
                          strokeWidth: 3,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Text(
                          _activeChapterTitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            if (canRenderViewer && _loadError == null)
              AnimatedPositioned(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                top: _isFullScreen ? -(topPadding + 64) : 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: EdgeInsets.fromLTRB(6, topPadding + 4, 16, 14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.90),
                        Colors.black.withValues(alpha: 0.55),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                        onPressed: () =>
                            Navigator.of(context).pop(_didStatusChange),
                      ),
                      Expanded(
                        child: Text(
                          _activeChapterTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (isOfflineMode) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.success.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'Downloaded',
                            style: TextStyle(
                              color: AppColors.success,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                      if (_totalPages > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '$_currentPage / $_totalPages',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

            if (canRenderViewer &&
                _isDocumentReady &&
                _loadError == null &&
                nextChapter != null)
              AnimatedPositioned(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                bottom:
                    _isFullScreen ? -(bottomPadding + 72) : bottomPadding + 16,
                right: 16,
                child: ElevatedButton.icon(
                  onPressed: _goToNextChapter,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                  label: Text('Next: Ch. ${nextChapter.chapterNumber}'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.surface.withValues(alpha: 0.92),
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.border),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class MangaAccessStatusConstants {
  static const int guestFreeChapterLimit =
      MangaPaymentStatus.guestFreeChapterLimit;
}

class _AuthRequiredOverlay extends StatelessWidget {
  const _AuthRequiredOverlay({
    required this.chapterTitle,
    required this.onSignIn,
    required this.onBack,
  });

  final String chapterTitle;
  final VoidCallback onSignIn;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.lock_outline_rounded,
              color: AppColors.accent,
              size: 42,
            ),
            const SizedBox(height: 16),
            const Text(
              'Sign in to read',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Sign in to your Flip·Leaf account to read "$chapterTitle".',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: onSignIn,
                child: const Text('Sign in'),
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: onBack,
              child: const Text(
                'Go back',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReaderErrorOverlay extends StatelessWidget {
  const _ReaderErrorOverlay({
    required this.message,
    required this.onRetry,
    required this.onBack,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.menu_book_outlined,
              color: AppColors.textSecondary,
              size: 42,
            ),
            const SizedBox(height: 14),
            const Text(
              'Could not open chapter',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton(onPressed: onBack, child: const Text('Back')),
                const SizedBox(width: 12),
                ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
