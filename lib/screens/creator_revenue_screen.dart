import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:emanga_app/Model/payment_models.dart';
import 'package:emanga_app/Widgets/creator_price_sheet.dart';
import 'package:emanga_app/core/app_theme.dart';
import 'package:emanga_app/core/currency_format.dart';
import 'package:emanga_app/services/creator_service.dart';

class CreatorRevenueScreen extends StatefulWidget {
  const CreatorRevenueScreen({super.key});

  @override
  State<CreatorRevenueScreen> createState() => _CreatorRevenueScreenState();
}

class _CreatorRevenueScreenState extends State<CreatorRevenueScreen> {
  final CreatorService _creatorService = CreatorService();
  final TextEditingController _upiController = TextEditingController();

  bool _isLoading = true;
  bool _isSubmittingPayout = false;
  bool _hasPreFilledUpi = false;
  String? _errorMessage;
  String? _payoutError;
  CreatorRevenueSummary? _summary;

  @override
  void initState() {
    super.initState();
    _loadRevenue();
  }

  @override
  void dispose() {
    _upiController.dispose();
    super.dispose();
  }

  Future<void> _loadRevenue() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final summary = await _creatorService.fetchRevenue();
      if (!mounted) return;
      if (!_hasPreFilledUpi &&
          summary.savedUpiId != null &&
          summary.savedUpiId!.isNotEmpty) {
        _upiController.text = summary.savedUpiId!;
        _hasPreFilledUpi = true;
      }
      setState(() {
        _summary = summary;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _requestPayout() async {
    final summary = _summary;
    if (summary == null || !summary.canRequestPayout || _isSubmittingPayout) {
      return;
    }

    final upiId = _upiController.text.trim();
    if (upiId.isEmpty || !upiId.contains('@')) {
      setState(() {
        _payoutError = 'Enter a valid UPI ID (e.g. name@okaxis).';
      });
      return;
    }

    FocusScope.of(context).unfocus();
    HapticFeedback.lightImpact();

    setState(() {
      _isSubmittingPayout = true;
      _payoutError = null;
    });

    try {
      await _creatorService.requestPayout(upiId);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() => _isSubmittingPayout = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payout request submitted')),
      );
      await _loadRevenue();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmittingPayout = false;
        _payoutError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _openPriceSheet(CreatorMangaEarning series) async {
    final summary = _summary;
    if (summary == null) return;

    HapticFeedback.selectionClick();
    final updated = await showCreatorPriceSheet(
      context,
      mangaId: series.mangaId,
      mangaTitle: series.mangaTitle,
      initialUseDefault: !series.isCustomPrice,
      defaultPriceInr: summary.defaultPricePaise ~/ 100,
      defaultFreeChapterLimit: summary.defaultFreeChapterLimit,
      initialCustomPriceInr: series.effectivePricePaise ~/ 100,
      initialFreeChapterLimit: series.freeChapterLimit,
      minPriceInr: summary.minMangaPriceInr,
      maxPriceInr: summary.maxMangaPriceInr,
    );

    if (updated && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Updated pricing for ${series.mangaTitle}')),
      );
      await _loadRevenue();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Creator Revenue',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadRevenue,
            icon: const Icon(
              Icons.refresh_rounded,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _summary == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accent),
      );
    }

    if (_errorMessage != null && _summary == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadRevenue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final summary = _summary!;
    final dividerColor = Colors.white.withValues(alpha: 0.08);

    return RefreshIndicator(
      color: AppColors.accent,
      backgroundColor: AppColors.surface,
      onRefresh: _loadRevenue,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
        children: [
          // Top Balance Summary
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: dividerColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AVAILABLE BALANCE',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  formatInrFromPaise(summary.availableBalancePaise),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 14),
                Divider(height: 1, color: dividerColor),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _MetricStat(
                        label: 'Total Earned',
                        value: formatInrFromPaise(summary.totalEarnedPaise),
                      ),
                    ),
                    Expanded(
                      child: _MetricStat(
                        label: 'Paid Out',
                        value: formatInrFromPaise(summary.paidOutPaise),
                      ),
                    ),
                    Expanded(
                      child: _MetricStat(
                        label: 'Total Unlocks',
                        value: '${summary.totalUnlocks}',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'You keep ${summary.creatorRevenueSharePercent}% of every series unlock.',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
          const _SectionTitle('Withdraw via UPI'),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: dividerColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _upiController,
                  enabled: !_isSubmittingPayout,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Your UPI ID',
                    hintText: 'yourname@okaxis',
                    filled: true,
                    fillColor: AppColors.background,
                  ),
                ),
                if (_payoutError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _payoutError!,
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed:
                        (summary.canRequestPayout && !_isSubmittingPayout)
                            ? _requestPayout
                            : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppColors.surfaceElevated,
                      disabledForegroundColor: AppColors.textMuted,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    child: _isSubmittingPayout
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.2,
                            ),
                          )
                        : Text(
                            summary.canRequestPayout
                                ? 'Request Payout'
                                : 'Minimum payout is ${formatInrFromPaise(summary.minPayoutPaise)}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
          const _SectionTitle('Earnings by Series'),
          const SizedBox(height: 10),
          if (summary.seriesEarnings.isEmpty)
            _EmptyNote(
              text: 'No series earnings recorded yet.',
              borderColor: dividerColor,
            )
          else
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: dividerColor),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < summary.seriesEarnings.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: dividerColor),
                    _SeriesEarningRow(
                      series: summary.seriesEarnings[i],
                      onSetPrice: () =>
                          _openPriceSheet(summary.seriesEarnings[i]),
                    ),
                  ],
                ],
              ),
            ),

          const SizedBox(height: 24),
          const _SectionTitle('Payout History'),
          const SizedBox(height: 10),
          if (summary.payoutHistory.isEmpty)
            _EmptyNote(
              text: 'No payout requests yet.',
              borderColor: dividerColor,
            )
          else
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: dividerColor),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < summary.payoutHistory.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: dividerColor),
                    _PayoutHistoryRow(entry: summary.payoutHistory[i]),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 15.5,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _MetricStat extends StatelessWidget {
  const _MetricStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 15.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote({required this.text, required this.borderColor});

  final String text;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 13.5,
        ),
      ),
    );
  }
}

class _SeriesEarningRow extends StatelessWidget {
  const _SeriesEarningRow({
    required this.series,
    required this.onSetPrice,
  });

  final CreatorMangaEarning series;
  final VoidCallback onSetPrice;

  @override
  Widget build(BuildContext context) {
    final priceLabel =
        '${formatInrFromPaise(series.effectivePricePaise)} ${series.isCustomPrice ? 'Custom' : 'Default'}';

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  series.mangaTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: series.isCustomPrice
                            ? AppColors.accentMuted
                            : AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        priceLabel,
                        style: TextStyle(
                          color: series.isCustomPrice
                              ? AppColors.accent
                              : AppColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${series.freeChapterLimit} free ch',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${series.unlocksCount} unlocks • Earned ${formatInrFromPaise(series.earnedPaise)}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onSetPrice,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.accent,
              backgroundColor: AppColors.background,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: const Size(0, 34),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Set Price',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _PayoutHistoryRow extends StatelessWidget {
  const _PayoutHistoryRow({required this.entry});

  final CreatorPayoutEntry entry;

  @override
  Widget build(BuildContext context) {
    final badgeColor = entry.isPaid
        ? AppColors.success
        : entry.isRejected
            ? AppColors.danger
            : AppColors.warning;
    final badgeLabel = entry.isPaid
        ? 'Paid'
        : entry.isRejected
            ? 'Rejected'
            : 'Pending';

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                formatInrFromPaise(entry.amountPaise),
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(
                    color: badgeColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                formatShortTimestamp(entry.createdAt),
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            entry.upiId,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12.5,
            ),
          ),
          if (entry.isRejected && entry.rejectionReason != null) ...[
            const SizedBox(height: 6),
            Text(
              'Reason: ${entry.rejectionReason}',
              style: const TextStyle(
                color: AppColors.danger,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
