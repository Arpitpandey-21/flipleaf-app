import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:emanga_app/core/app_theme.dart';
import 'package:emanga_app/services/creator_service.dart';

/// Opens a bottom sheet allowing creators to use platform default pricing
/// or configure a custom unlock price and free chapter limit for a series.
/// Returns `true` when pricing was updated.
Future<bool> showCreatorPriceSheet(
  BuildContext context, {
  required int mangaId,
  required String mangaTitle,
  required bool initialUseDefault,
  required int defaultPriceInr,
  required int defaultFreeChapterLimit,
  int? initialCustomPriceInr,
  int? initialFreeChapterLimit,
  int minPriceInr = 5,
  int maxPriceInr = 499,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _CreatorPriceSheet(
      mangaId: mangaId,
      mangaTitle: mangaTitle,
      initialUseDefault: initialUseDefault,
      defaultPriceInr: defaultPriceInr,
      defaultFreeChapterLimit: defaultFreeChapterLimit,
      initialCustomPriceInr: initialCustomPriceInr,
      initialFreeChapterLimit: initialFreeChapterLimit,
      minPriceInr: minPriceInr,
      maxPriceInr: maxPriceInr,
    ),
  );
  return result == true;
}

class _CreatorPriceSheet extends StatefulWidget {
  const _CreatorPriceSheet({
    required this.mangaId,
    required this.mangaTitle,
    required this.initialUseDefault,
    required this.defaultPriceInr,
    required this.defaultFreeChapterLimit,
    this.initialCustomPriceInr,
    this.initialFreeChapterLimit,
    required this.minPriceInr,
    required this.maxPriceInr,
  });

  final int mangaId;
  final String mangaTitle;
  final bool initialUseDefault;
  final int defaultPriceInr;
  final int defaultFreeChapterLimit;
  final int? initialCustomPriceInr;
  final int? initialFreeChapterLimit;
  final int minPriceInr;
  final int maxPriceInr;

  @override
  State<_CreatorPriceSheet> createState() => _CreatorPriceSheetState();
}

class _CreatorPriceSheetState extends State<_CreatorPriceSheet> {
  final CreatorService _creatorService = CreatorService();
  late final TextEditingController _priceController;
  late final TextEditingController _freeLimitController;

  late bool _usePlatformDefault;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _usePlatformDefault = widget.initialUseDefault;
    _priceController = TextEditingController(
      text: (widget.initialCustomPriceInr ?? widget.defaultPriceInr).toString(),
    );
    _freeLimitController = TextEditingController(
      text: (widget.initialFreeChapterLimit ?? widget.defaultFreeChapterLimit)
          .toString(),
    );
  }

  @override
  void dispose() {
    _priceController.dispose();
    _freeLimitController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;

    FocusScope.of(context).unfocus();
    int? customPrice;
    int? freeLimit;

    if (!_usePlatformDefault) {
      customPrice = int.tryParse(_priceController.text.trim());
      freeLimit = int.tryParse(_freeLimitController.text.trim());

      if (customPrice == null ||
          customPrice < widget.minPriceInr ||
          customPrice > widget.maxPriceInr) {
        setState(() {
          _errorMessage =
              'Custom price must be between ₹${widget.minPriceInr} and ₹${widget.maxPriceInr}.';
        });
        return;
      }

      if (freeLimit == null || freeLimit < 0) {
        setState(() {
          _errorMessage = 'Free chapters must be 0 or greater.';
        });
        return;
      }
    }

    HapticFeedback.lightImpact();
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await _creatorService.updateMangaPricing(
        mangaId: widget.mangaId,
        usePlatformDefault: _usePlatformDefault,
        customPriceInr: customPrice,
        freeChapterLimit: freeLimit,
      );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final borderColor = Colors.white.withValues(alpha: 0.08);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(22, 12, 22, bottomInset + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'SERIES PRICING',
              style: TextStyle(
                color: AppColors.accent,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              widget.mangaTitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 18),

            // Mode selector
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _ModeTab(
                      label: 'Use Platform Default',
                      selected: _usePlatformDefault,
                      onTap: _isSaving
                          ? null
                          : () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _usePlatformDefault = true;
                                _errorMessage = null;
                              });
                            },
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: _ModeTab(
                      label: 'Set Custom Price',
                      selected: !_usePlatformDefault,
                      onTap: _isSaving
                          ? null
                          : () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _usePlatformDefault = false;
                                _errorMessage = null;
                              });
                            },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (_usePlatformDefault)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Platform Default: ₹${widget.defaultPriceInr}',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'First ${widget.defaultFreeChapterLimit} chapters stay free. Changes to global pricing apply automatically.',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              TextField(
                controller: _priceController,
                enabled: !_isSaving,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
                decoration: InputDecoration(
                  labelText: 'Custom Unlock Price (₹)',
                  helperText:
                      'Allowed range: ₹${widget.minPriceInr} – ₹${widget.maxPriceInr}',
                  helperStyle: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                  filled: true,
                  fillColor: AppColors.background,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _freeLimitController,
                enabled: !_isSaving,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
                decoration: const InputDecoration(
                  labelText: 'Free Chapters',
                  helperText: 'Chapters 1 up to this number remain free',
                  helperStyle: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                  filled: true,
                  fillColor: AppColors.background,
                ),
              ),
            ],

            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                style: const TextStyle(
                  color: AppColors.danger,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],

            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.surfaceElevated,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.4,
                        ),
                      )
                    : const Text(
                        'Save Pricing',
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
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.surfaceElevated : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: selected ? AppColors.textPrimary : AppColors.textSecondary,
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
