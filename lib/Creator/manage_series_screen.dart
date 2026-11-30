import 'dart:io';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:emanga_app/Manga/reader_screen.dart';
import 'package:emanga_app/Model/chapter_model.dart';
import 'package:emanga_app/Model/manga_model.dart';
import 'package:emanga_app/core/app_theme.dart';
import 'package:emanga_app/core/cover_art.dart';
import 'package:emanga_app/services/creator_service.dart';

class ManageSeriesScreen extends StatefulWidget {
  const ManageSeriesScreen({
    super.key,
    required this.manga,
    this.openUploadOnStart = false,
  });

  final MangaModel manga;
  final bool openUploadOnStart;

  @override
  State<ManageSeriesScreen> createState() => _ManageSeriesScreenState();
}

class _ManageSeriesScreenState extends State<ManageSeriesScreen> {
  final CreatorService _creatorService = CreatorService();

  List<ChapterModel> _chapters = [];
  bool _isLoading = true;
  bool _didModifySeries = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _loadChapters().then((_) {
      if (widget.openUploadOnStart && mounted) {
        _openUploadSheet();
      }
    });
  }

  Future<void> _loadChapters() async {
    setState(() {
      _isLoading = true;
      _errorText = null;
    });

    try {
      final list = await _creatorService.fetchChapters(widget.manga.id);
      if (!mounted) return;
      setState(() {
        _chapters = list;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorText = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  int get _nextChapterNumber {
    if (_chapters.isEmpty) return 1;
    var maxNum = 0;
    for (final ch in _chapters) {
      if (ch.chapterNumber > maxNum) maxNum = ch.chapterNumber;
    }
    return maxNum + 1;
  }

  Future<void> _openUploadSheet() async {
    HapticFeedback.lightImpact();
    final uploaded = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _UploadChapterSheet(
        mangaId: widget.manga.id,
        defaultChapterNumber: _nextChapterNumber,
        creatorService: _creatorService,
      ),
    );

    if (uploaded == true && mounted) {
      _didModifySeries = true;
      await _loadChapters();
    }
  }

  Future<void> _confirmDeleteChapter(ChapterModel chapter) async {
    HapticFeedback.lightImpact();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Delete chapter?',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'Chapter ${chapter.chapterNumber} (${chapter.title}) will be permanently removed.',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Delete',
              style: TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _creatorService.deleteChapter(
        mangaId: widget.manga.id,
        chapterId: chapter.id,
      );
      _didModifySeries = true;
      if (!mounted) return;
      setState(() {
        _chapters.removeWhere((c) => c.id == chapter.id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Deleted Chapter ${chapter.chapterNumber}.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<void> _confirmDeleteSeries() async {
    HapticFeedback.lightImpact();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Delete series?',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          '${widget.manga.title} and all of its chapters will be permanently deleted.',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Delete',
              style: TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _creatorService.deleteManga(widget.manga.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted ${widget.manga.title}.')),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  void _previewChapter(ChapterModel chapter) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReaderScreen(
          mangaId: widget.manga.id,
          chapterId: chapter.id,
          chapterTitle: 'Ch. ${chapter.chapterNumber} • ${chapter.title}',
          mangaTitle: widget.manga.title,
          mangaGenre: widget.manga.subtitleLabel,
          coverImageUrl: widget.manga.coverImageUrl,
          chapterNumber: chapter.chapterNumber,
          rawChapterTitle: chapter.title,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dividerColor = Colors.white.withValues(alpha: 0.08);
    final status = (widget.manga.status ?? 'ONGOING').toUpperCase();
    final isCompleted = status == 'COMPLETED';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_didModifySeries);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            onPressed: () => Navigator.of(context).pop(_didModifySeries),
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: AppColors.textPrimary,
              size: 19,
            ),
          ),
          title: const Text(
            'Manage Series',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          centerTitle: false,
          actions: [
            PopupMenuButton<String>(
              color: AppColors.surface,
              icon: const Icon(
                Icons.more_vert_rounded,
                color: AppColors.textPrimary,
              ),
              onSelected: (value) {
                if (value == 'delete') _confirmDeleteSeries();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'delete',
                  child: Text(
                    'Delete series',
                    style: TextStyle(
                      color: AppColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: _loadChapters,
            color: AppColors.accent,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                // Series Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 78,
                          height: 117,
                          child: MangaCoverImage(
                            title: widget.manga.title,
                            imageUrl: widget.manga.coverImageUrl,
                            preferPlaceholderOnError: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.manga.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                              ),
                            ),
                            if (widget.manga.author != null &&
                                widget.manga.author!.trim().isNotEmpty) ...[
                              const SizedBox(height: 5),
                              Text(
                                widget.manga.author!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isCompleted
                                        ? AppColors.success
                                            .withValues(alpha: 0.14)
                                        : AppColors.accentMuted,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    status,
                                    style: TextStyle(
                                      color: isCompleted
                                          ? AppColors.success
                                          : AppColors.accent,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ),
                                Text(
                                  _isLoading
                                      ? 'Loading chapters...'
                                      : '${_chapters.length} chapter${_chapters.length == 1 ? '' : 's'}',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Primary Upload Chapter CTA
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _openUploadSheet,
                      icon: const Icon(Icons.upload_file_rounded, size: 20),
                      label: const Text(
                        'Upload Chapter',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),

                Divider(height: 1, color: dividerColor),

                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
                  child: Text(
                    'Chapters',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),

                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 36),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.accent,
                        strokeWidth: 2.5,
                      ),
                    ),
                  )
                else if (_errorText != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 20,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _errorText!,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _loadChapters,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  )
                else if (_chapters.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 36),
                    child: Center(
                      child: Text(
                        'No chapters uploaded yet. Tap Upload Chapter above to add Chapter 1.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13.5,
                          height: 1.45,
                        ),
                      ),
                    ),
                  )
                else
                  ...List.generate(_chapters.length, (index) {
                    final chapter = _chapters[index];
                    return Column(
                      children: [
                        InkWell(
                          onTap: () => _previewChapter(chapter),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 13,
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 44,
                                  child: Text(
                                    'Ch. ${chapter.chapterNumber}',
                                    style: const TextStyle(
                                      color: AppColors.accent,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    chapter.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  onPressed: () =>
                                      _confirmDeleteChapter(chapter),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: AppColors.textSecondary,
                                    size: 20,
                                  ),
                                  tooltip: 'Delete chapter',
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (index != _chapters.length - 1)
                          Divider(
                            height: 1,
                            indent: 20,
                            endIndent: 20,
                            color: dividerColor,
                          ),
                      ],
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// CHAPTER PDF UPLOAD BOTTOM SHEET WITH LIVE PROGRESS + CANCEL SUPPORT
// ============================================================================

class _UploadChapterSheet extends StatefulWidget {
  const _UploadChapterSheet({
    required this.mangaId,
    required this.defaultChapterNumber,
    required this.creatorService,
  });

  final int mangaId;
  final int defaultChapterNumber;
  final CreatorService creatorService;

  @override
  State<_UploadChapterSheet> createState() => _UploadChapterSheetState();
}

class _UploadChapterSheetState extends State<_UploadChapterSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _numberController;
  final _titleController = TextEditingController();

  CancelToken? _cancelToken;
  File? _pdfFile;
  String? _pdfName;
  int _pdfBytes = 0;

  bool _isUploading = false;
  double _uploadProgress = 0;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _numberController = TextEditingController(
      text: widget.defaultChapterNumber.toString(),
    );
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    _numberController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickPdf() async {
    if (_isUploading) return;
    HapticFeedback.selectionClick();

    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (picked == null || !mounted) return;

    final path = picked.path;
    if (path == null) {
      setState(() => _errorText = 'Could not read the selected file path.');
      return;
    }

    final file = File(path);
    final size = await file.length();
    if (!mounted) return;

    if (size > CreatorService.maxPdfBytes) {
      setState(() => _errorText = 'Chapter PDF must be 50 MB or smaller.');
      return;
    }

    setState(() {
      _pdfFile = file;
      _pdfName = picked.name;
      _pdfBytes = size;
      _errorText = null;
    });
  }

  String _formatMb(int bytes) {
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }

  Future<void> _startUpload() async {
    if (_isUploading) return;
    if (!_formKey.currentState!.validate()) return;

    if (_pdfFile == null) {
      setState(() => _errorText = 'Select a PDF file to upload.');
      return;
    }

    final chapterNumber = int.tryParse(_numberController.text.trim());
    if (chapterNumber == null || chapterNumber <= 0) {
      setState(() => _errorText = 'Enter a valid chapter number.');
      return;
    }

    FocusScope.of(context).unfocus();
    HapticFeedback.lightImpact();

    _cancelToken?.cancel();
    _cancelToken = CancelToken();

    setState(() {
      _isUploading = true;
      _uploadProgress = 0;
      _errorText = null;
    });

    try {
      await widget.creatorService.uploadChapterWithProgress(
        mangaId: widget.mangaId,
        chapterNumber: chapterNumber,
        title: _titleController.text,
        pdfFile: _pdfFile!,
        cancelToken: _cancelToken,
        onSendProgress: (sent, total) {
          if (!mounted || total <= 0) return;
          setState(() {
            _uploadProgress = (sent / total).clamp(0.0, 1.0);
          });
        },
      );

      if (!mounted) return;
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      final isCancelled =
          e is DioException && e.type == DioExceptionType.cancel;
      setState(() {
        _isUploading = false;
        _uploadProgress = 0;
        _errorText = isCancelled
            ? 'Upload cancelled.'
            : e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _cancelUpload() {
    if (!_isUploading) return;
    _cancelToken?.cancel('Cancelled by user');
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final pct = (_uploadProgress * 100).round();

    return PopScope(
      canPop: !_isUploading,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 24),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Upload Chapter',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: _isUploading
                          ? null
                          : () => Navigator.of(context).pop(false),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.textSecondary,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                const Text(
                  'Chapter Number',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _numberController,
                  enabled: !_isUploading,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(hintText: '1'),
                  validator: (val) {
                    final parsed = int.tryParse((val ?? '').trim());
                    if (parsed == null || parsed <= 0) {
                      return 'Enter a chapter number greater than 0';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                const Text(
                  'Chapter Title',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _titleController,
                  enabled: !_isUploading,
                  textInputAction: TextInputAction.done,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(
                    hintText: 'Enter chapter title',
                  ),
                  validator: (val) {
                    if ((val?.trim() ?? '').isEmpty) {
                      return 'Enter a chapter title';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                InkWell(
                  onTap: _isUploading ? null : _pickPdf,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.picture_as_pdf_outlined,
                          color: AppColors.accent,
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _pdfName ?? 'Choose PDF File',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _pdfFile != null
                                    ? _formatMb(_pdfBytes)
                                    : 'PDF up to 50 MB',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          _pdfFile != null ? 'Change' : 'Browse',
                          style: const TextStyle(
                            color: AppColors.accent,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                if (_isUploading) ...[
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Uploading chapter...',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '$pct%',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: _uploadProgress > 0 ? _uploadProgress : null,
                      minHeight: 6,
                      backgroundColor: AppColors.border,
                      valueColor: const AlwaysStoppedAnimation(
                        AppColors.accent,
                      ),
                    ),
                  ),
                ],

                if (_errorText != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _errorText!,
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],

                const SizedBox(height: 22),
                Row(
                  children: [
                    if (_isUploading) ...[
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: OutlinedButton(
                            onPressed: _cancelUpload,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.textPrimary,
                              side: const BorderSide(color: AppColors.border),
                            ),
                            child: const Text('Cancel'),
                          ),
                        ),
                      ),
                    ] else
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            onPressed: _startUpload,
                            child: const Text(
                              'Publish Chapter',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
