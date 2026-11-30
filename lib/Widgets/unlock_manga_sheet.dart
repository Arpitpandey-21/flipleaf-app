import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:emanga_app/Model/payment_models.dart';
import 'package:emanga_app/core/app_theme.dart';
import 'package:emanga_app/services/payment_service.dart';

/// Opens the static QR UPI paywall bottom sheet with 1-tap payment confirmation.
/// Returns `true` if the series is verified and unlocked.
Future<bool> showUnlockMangaSheet(
  BuildContext context, {
  required int mangaId,
  required String mangaTitle,
  required MangaPaymentStatus initialStatus,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _UnlockMangaSheet(
      mangaId: mangaId,
      mangaTitle: mangaTitle,
      initialStatus: initialStatus,
    ),
  );
  return result == true;
}

class _UnlockMangaSheet extends StatefulWidget {
  const _UnlockMangaSheet({
    required this.mangaId,
    required this.mangaTitle,
    required this.initialStatus,
  });

  final int mangaId;
  final String mangaTitle;
  final MangaPaymentStatus initialStatus;

  @override
  State<_UnlockMangaSheet> createState() => _UnlockMangaSheetState();
}

class _UnlockMangaSheetState extends State<_UnlockMangaSheet> {
  final PaymentService _paymentService = PaymentService();

  late MangaPaymentStatus _status;
  bool _isSubmitting = false;
  bool _isRefreshing = false;
  String? _errorMessage;
  String? _statusNote;

  @override
  void initState() {
    super.initState();
    _status = widget.initialStatus;
  }

  Future<void> _copyUpiId() async {
    if (_status.upiId.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: _status.upiId));
    HapticFeedback.selectionClick();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('UPI ID copied'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _requestUnlock() async {
    if (_isSubmitting) return;

    HapticFeedback.lightImpact();
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _statusNote = null;
    });

    try {
      final updated = await _paymentService.requestUnlock(widget.mangaId);
      if (!mounted) return;

      if (updated != null && updated.unlocked) {
        HapticFeedback.mediumImpact();
        Navigator.of(context).pop(true);
        return;
      }

      HapticFeedback.mediumImpact();
      setState(() {
        _isSubmitting = false;
        _status = (updated ?? _status).copyWith(
          pending: true,
          clearRejectionReason: true,
        );
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _refreshStatus() async {
    if (_isRefreshing) return;
    HapticFeedback.selectionClick();

    setState(() {
      _isRefreshing = true;
      _errorMessage = null;
      _statusNote = null;
    });

    try {
      final latest = await _paymentService.fetchStatus(widget.mangaId);
      if (!mounted) return;

      if (latest.unlocked) {
        HapticFeedback.mediumImpact();
        Navigator.of(context).pop(true);
        return;
      }

      setState(() {
        _isRefreshing = false;
        _status = latest;
        if (latest.pending) {
          _statusNote = 'Still awaiting approval. Check again shortly.';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isRefreshing = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final dividerColor = Colors.white.withValues(alpha: 0.08);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(22, 12, 22, bottomInset + 24),
        child: _status.pending
            ? _buildPendingState(dividerColor)
            : _buildPaymentFormState(dividerColor),
      ),
    );
  }

  Widget _buildPaymentFormState(Color dividerColor) {
    final rejectionReason = _status.lastRejectionReason;
    final hasUpiId = _status.upiId.isNotEmpty;

    return Column(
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
          'SERIES PASS',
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
            fontSize: 21,
            fontWeight: FontWeight.w800,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Unlock Chapter ${_status.freeChapterLimit + 1} and all upcoming chapters forever.',
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13.5,
            height: 1.45,
          ),
        ),

        if (rejectionReason != null) ...[
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.danger.withValues(alpha: 0.35),
              ),
            ),
            child: Text(
              'Previous request rejected: $rejectionReason',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ),
        ],

        const SizedBox(height: 18),
        Center(
          child: Container(
            height: 210,
            width: 210,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: dividerColor),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'lib/assets/Images/upi_qr.jpeg',
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.qr_code_2_rounded,
                        size: 44,
                        color: Color(0xFF1C1C22),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'QR unavailable',
                        style: TextStyle(
                          color: Color(0xFF1C1C22),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

        if (hasUpiId) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: dividerColor),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _status.upiId,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Pay ₹${_status.unlockPriceInr} • ${_status.payeeName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: _copyUpiId,
                  icon: const Icon(Icons.copy_rounded, size: 15),
                  label: const Text(
                    'Copy UPI ID',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.accent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: const Size(0, 34),
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 14),
        Text(
          'Scan the QR or pay ₹${_status.unlockPriceInr} via GPay, PhonePe, or Paytm, then tap below to request verification.',
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13,
            height: 1.45,
          ),
        ),

        if (_errorMessage != null) ...[
          const SizedBox(height: 10),
          Text(
            _errorMessage!,
            style: const TextStyle(
              color: AppColors.danger,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],

        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: _isSubmitting ? null : _requestUnlock,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppColors.surfaceElevated,
              disabledForegroundColor: AppColors.textMuted,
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
                : Text(
                    'I Have Paid ₹${_status.unlockPriceInr}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildPendingState(Color dividerColor) {
    return Column(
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
        const SizedBox(height: 22),
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.warning.withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.hourglass_top_rounded,
            color: AppColors.warning,
            size: 24,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Verification Pending',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 21,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          widget.mangaTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        Divider(height: 1, color: dividerColor),
        const SizedBox(height: 14),
        const Text(
          'Your payment is being verified by the admin. Usually approved within a few minutes.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13.5,
            height: 1.45,
          ),
        ),

        if (_statusNote != null) ...[
          const SizedBox(height: 10),
          Text(
            _statusNote!,
            style: const TextStyle(
              color: AppColors.warning,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],

        if (_errorMessage != null) ...[
          const SizedBox(height: 10),
          Text(
            _errorMessage!,
            style: const TextStyle(
              color: AppColors.danger,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],

        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: _isRefreshing ? null : _refreshStatus,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isRefreshing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.4,
                    ),
                  )
                : const Text(
                    'Refresh Status',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
