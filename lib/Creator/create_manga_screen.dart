import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'package:emanga_app/core/app_theme.dart';
import 'package:emanga_app/services/catalog_store.dart';
import 'package:emanga_app/services/creator_service.dart';

class CreateMangaScreen extends StatefulWidget {
  const CreateMangaScreen({super.key});

  @override
  State<CreateMangaScreen> createState() => _CreateMangaScreenState();
}

class _CreateMangaScreenState extends State<CreateMangaScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _authorController = TextEditingController();
  final _synopsisController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  final CreatorService _creatorService = CreatorService();

  CancelToken? _cancelToken;
  File? _coverFile;
  String _status = 'ONGOING';
  bool _isSubmitting = false;
  String? _errorText;

  @override
  void dispose() {
    _cancelToken?.cancel();
    _titleController.dispose();
    _authorController.dispose();
    _synopsisController.dispose();
    super.dispose();
  }

  Future<void> _pickCoverImage() async {
    if (_isSubmitting) return;
    HapticFeedback.selectionClick();

    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 92,
    );
    if (picked == null || !mounted) return;

    final file = File(picked.path);
    final sizeBytes = await file.length();
    if (!mounted) return;

    if (sizeBytes > CreatorService.maxCoverBytes) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cover image must be 5 MB or smaller.'),
        ),
      );
      return;
    }

    setState(() {
      _coverFile = file;
      _errorText = null;
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    if (_coverFile == null) {
      setState(() => _errorText = 'Select a cover image for your series.');
      return;
    }

    FocusScope.of(context).unfocus();
    HapticFeedback.lightImpact();

    _cancelToken?.cancel();
    _cancelToken = CancelToken();

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    try {
      await _creatorService.createMangaWithCover(
        title: _titleController.text,
        author: _authorController.text,
        description: _synopsisController.text,
        status: _status,
        coverFile: _coverFile!,
        cancelToken: _cancelToken,
      );

      await CatalogStore.instance.load(force: true);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Series created.')),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorText = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).maybePop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textPrimary,
            size: 19,
          ),
        ),
        title: const Text(
          'New Series',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 10, 20, bottomInset + 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 2:3 Cover Selector
                Center(
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: _pickCoverImage,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: 146,
                            height: 219,
                            color: AppColors.surface,
                            child: _coverFile != null
                                ? Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Image.file(
                                        _coverFile!,
                                        fit: BoxFit.cover,
                                      ),
                                      Positioned(
                                        left: 8,
                                        right: 8,
                                        bottom: 8,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.black
                                                .withValues(alpha: 0.72),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          alignment: Alignment.center,
                                          child: const Text(
                                            'Change Cover',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                : const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.add_photo_alternate_outlined,
                                        color: AppColors.textSecondary,
                                        size: 32,
                                      ),
                                      SizedBox(height: 10),
                                      Text(
                                        'Add Cover',
                                        style: TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        '2:3 • Max 5 MB',
                                        style: TextStyle(
                                          color: AppColors.textMuted,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                const _FieldLabel('Title'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _titleController,
                  textInputAction: TextInputAction.next,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(
                    hintText: 'Series title',
                  ),
                  validator: (val) {
                    if ((val?.trim() ?? '').length < 2) {
                      return 'Enter a series title';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),

                const _FieldLabel('Author'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _authorController,
                  textInputAction: TextInputAction.next,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(
                    hintText: 'Creator or pen name',
                  ),
                  validator: (val) {
                    if ((val?.trim() ?? '').isEmpty) {
                      return 'Enter an author name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),

                const _FieldLabel('Synopsis'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _synopsisController,
                  minLines: 4,
                  maxLines: 6,
                  textInputAction: TextInputAction.newline,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(
                    hintText: 'Write a short summary of the story...',
                    alignLabelWithHint: true,
                  ),
                  validator: (val) {
                    if ((val?.trim() ?? '').length < 10) {
                      return 'Enter at least 10 characters for the synopsis';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),

                const _FieldLabel('Status'),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      _StatusOption(
                        label: 'ONGOING',
                        selected: _status == 'ONGOING',
                        onTap: () {
                          if (_isSubmitting) return;
                          HapticFeedback.selectionClick();
                          setState(() => _status = 'ONGOING');
                        },
                      ),
                      _StatusOption(
                        label: 'COMPLETED',
                        selected: _status == 'COMPLETED',
                        onTap: () {
                          if (_isSubmitting) return;
                          HapticFeedback.selectionClick();
                          setState(() => _status = 'COMPLETED');
                        },
                      ),
                    ],
                  ),
                ),

                if (_errorText != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _errorText!,
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],

                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:
                          AppColors.accent.withValues(alpha: 0.45),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.4,
                            ),
                          )
                        : const Text(
                            'Create Series',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _StatusOption extends StatelessWidget {
  const _StatusOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? AppColors.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : AppColors.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
        ),
      ),
    );
  }
}
