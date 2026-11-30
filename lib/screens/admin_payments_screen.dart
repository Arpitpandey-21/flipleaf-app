import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:emanga_app/Model/payment_models.dart';
import 'package:emanga_app/core/app_theme.dart';
import 'package:emanga_app/core/currency_format.dart';
import 'package:emanga_app/services/payment_service.dart';

enum _CreatorPricingFilter { all, custom, defaultOnly }

class AdminPaymentsScreen extends StatefulWidget {
  const AdminPaymentsScreen({super.key});

  @override
  State<AdminPaymentsScreen> createState() => _AdminPaymentsScreenState();
}

class _AdminPaymentsScreenState extends State<AdminPaymentsScreen>
    with SingleTickerProviderStateMixin {
  final PaymentService _paymentService = PaymentService();
  late final TabController _tabController;

  // Overview state
  bool _isLoadingOverview = true;
  String? _overviewError;
  AdminOverviewMetrics? _overview;

  // Approvals state
  String _requestFilter = 'PENDING';
  bool _isLoadingRequests = true;
  String? _requestsError;
  List<AdminPaymentRequest> _requests = [];

  // Creators & Pricing state
  _CreatorPricingFilter _pricingFilter = _CreatorPricingFilter.all;
  bool _isLoadingCreators = true;
  String? _creatorsError;
  List<AdminCreatorMangaPricing> _creatorsPricing = [];

  // Payouts state
  String _payoutFilter = 'PENDING';
  bool _isLoadingPayouts = true;
  String? _payoutsError;
  List<AdminPayoutRequest> _payouts = [];

  // Config state
  final _configFormKey = GlobalKey<FormState>();
  final _freeLimitController = TextEditingController();
  final _unlockPriceController = TextEditingController();
  final _upiIdController = TextEditingController();
  final _payeeNameController = TextEditingController();
  final _creatorShareController = TextEditingController();
  final _minPayoutController = TextEditingController();
  final _minMangaPriceController = TextEditingController();
  final _maxMangaPriceController = TextEditingController();

  bool _isLoadingConfig = true;
  bool _isSavingConfig = false;
  String? _configError;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _loadOverview();
    _loadRequests();
    _loadCreatorsPricing();
    _loadPayouts();
    _loadConfig();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _freeLimitController.dispose();
    _unlockPriceController.dispose();
    _upiIdController.dispose();
    _payeeNameController.dispose();
    _creatorShareController.dispose();
    _minPayoutController.dispose();
    _minMangaPriceController.dispose();
    _maxMangaPriceController.dispose();
    super.dispose();
  }

  Future<void> _loadOverview() async {
    setState(() {
      _isLoadingOverview = true;
      _overviewError = null;
    });

    try {
      final data = await _paymentService.fetchAdminOverview();
      if (!mounted) return;
      setState(() {
        _overview = data;
        _isLoadingOverview = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingOverview = false;
        _overviewError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _loadRequests() async {
    setState(() {
      _isLoadingRequests = true;
      _requestsError = null;
    });

    try {
      final list = await _paymentService.fetchAdminRequests(
        status: _requestFilter,
      );
      if (!mounted) return;
      setState(() {
        _requests = list;
        _isLoadingRequests = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingRequests = false;
        _requestsError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _loadCreatorsPricing() async {
    setState(() {
      _isLoadingCreators = true;
      _creatorsError = null;
    });

    try {
      final list = await _paymentService.fetchAdminCreatorsPricing();
      if (!mounted) return;
      setState(() {
        _creatorsPricing = list;
        _isLoadingCreators = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingCreators = false;
        _creatorsError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _loadPayouts() async {
    setState(() {
      _isLoadingPayouts = true;
      _payoutsError = null;
    });

    try {
      final list = await _paymentService.fetchAdminPayouts(
        status: _payoutFilter,
      );
      if (!mounted) return;
      setState(() {
        _payouts = list;
        _isLoadingPayouts = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingPayouts = false;
        _payoutsError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _loadConfig() async {
    setState(() {
      _isLoadingConfig = true;
      _configError = null;
    });

    try {
      final cfg = await _paymentService.fetchPaymentConfig();
      if (!mounted) return;
      _populateConfigControllers(cfg);
      setState(() => _isLoadingConfig = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingConfig = false;
        _configError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _populateConfigControllers(PaymentConfigModel cfg) {
    _freeLimitController.text = cfg.defaultFreeChapterLimit.toString();
    _unlockPriceController.text = cfg.defaultUnlockPriceInr.toString();
    _upiIdController.text = cfg.upiId;
    _payeeNameController.text = cfg.payeeName;
    _creatorShareController.text = cfg.creatorRevenueSharePercent.toString();
    _minPayoutController.text = cfg.minPayoutInr.toString();
    _minMangaPriceController.text = cfg.minMangaPriceInr.toString();
    _maxMangaPriceController.text = cfg.maxMangaPriceInr.toString();
  }

  Future<void> _approveRequest(AdminPaymentRequest req) async {
    HapticFeedback.lightImpact();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Approve payment?',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'Unlock ${req.mangaTitle} (${formatInrFromPaise(req.amountPaise)}) for ${req.userDisplayLabel}.',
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
              'Approve',
              style: TextStyle(
                color: AppColors.success,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _paymentService.approveRequest(req.requestId);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() {
        _requests.removeWhere((item) => item.requestId == req.requestId);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Approved access for ${req.userEmail}')),
      );
      _loadOverview();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<void> _rejectRequest(AdminPaymentRequest req) async {
    HapticFeedback.lightImpact();
    final reason = await _showReasonDialog(
      title: 'Reject unlock request',
      subtitle: '${req.mangaTitle} • ${req.userEmail}',
      hintText: 'Reason (e.g. Payment not received)',
    );

    if (reason == null || reason.trim().isEmpty) return;

    try {
      await _paymentService.rejectRequest(
        requestId: req.requestId,
        reason: reason,
      );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() {
        _requests.removeWhere((item) => item.requestId == req.requestId);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment request rejected')),
      );
      _loadOverview();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<void> _markPayoutPaid(AdminPayoutRequest payout) async {
    HapticFeedback.lightImpact();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Mark payout as paid?',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'Confirm ${formatInrFromPaise(payout.amountPaise)} has been transferred to ${payout.upiId} for ${payout.creatorEmail}.',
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
              'Mark Paid',
              style: TextStyle(
                color: AppColors.success,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _paymentService.markPayoutPaid(payout.payoutId);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() {
        _payouts.removeWhere((item) => item.payoutId == payout.payoutId);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Marked ${formatInrFromPaise(payout.amountPaise)} payout as paid',
          ),
        ),
      );
      _loadOverview();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<void> _rejectPayout(AdminPayoutRequest payout) async {
    HapticFeedback.lightImpact();
    final reason = await _showReasonDialog(
      title: 'Reject payout',
      subtitle: '${payout.creatorEmail} • ${formatInrFromPaise(payout.amountPaise)}',
      hintText: 'Reason (e.g. Invalid UPI ID)',
    );

    if (reason == null || reason.trim().isEmpty) return;

    try {
      await _paymentService.rejectPayout(
        payoutId: payout.payoutId,
        reason: reason,
      );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() {
        _payouts.removeWhere((item) => item.payoutId == payout.payoutId);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payout request rejected')),
      );
      _loadOverview();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<String?> _showReasonDialog({
    required String title,
    required String subtitle,
    required String hintText,
  }) async {
    final reasonController = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              subtitle,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              autofocus: true,
              maxLines: 2,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(hintText: hintText),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () {
              final text = reasonController.text.trim();
              if (text.isEmpty) return;
              Navigator.of(ctx).pop(text);
            },
            child: const Text(
              'Reject',
              style: TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    reasonController.dispose();
    return reason;
  }

  Future<void> _copyUpiId(String upiId) async {
    if (upiId.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: upiId));
    HapticFeedback.selectionClick();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('UPI ID copied'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _saveConfig() async {
    if (_isSavingConfig) return;
    if (!_configFormKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    HapticFeedback.lightImpact();

    final minPrice = int.parse(_minMangaPriceController.text.trim());
    final maxPrice = int.parse(_maxMangaPriceController.text.trim());
    if (minPrice > maxPrice) {
      setState(() {
        _configError = 'Min Manga Price cannot exceed Max Manga Price.';
      });
      return;
    }

    setState(() {
      _isSavingConfig = true;
      _configError = null;
    });

    final model = PaymentConfigModel(
      defaultFreeChapterLimit: int.parse(_freeLimitController.text.trim()),
      defaultUnlockPriceInr: int.parse(_unlockPriceController.text.trim()),
      upiId: _upiIdController.text.trim(),
      payeeName: _payeeNameController.text.trim(),
      creatorRevenueSharePercent: int.parse(
        _creatorShareController.text.trim(),
      ),
      minPayoutInr: int.parse(_minPayoutController.text.trim()),
      minMangaPriceInr: minPrice,
      maxMangaPriceInr: maxPrice,
    );

    try {
      final updated = await _paymentService.updatePaymentConfig(model);
      if (!mounted) return;
      _populateConfigControllers(updated);

      setState(() => _isSavingConfig = false);
      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Platform configuration saved')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSavingConfig = false;
        _configError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = Colors.white.withValues(alpha: 0.08);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Admin Console',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          indicatorColor: AppColors.accent,
          indicatorWeight: 2.5,
          labelColor: AppColors.textPrimary,
          unselectedLabelColor: AppColors.textMuted,
          labelStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
          dividerColor: borderColor,
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Approvals'),
            Tab(text: 'Creators & Pricing'),
            Tab(text: 'Payouts'),
            Tab(text: 'Config'),
          ],
        ),
      ),
      body: SafeArea(
        child: TabBarView(
          controller: _tabController,
          children: [
            _buildOverviewTab(borderColor),
            _buildApprovalsTab(borderColor),
            _buildCreatorsPricingTab(borderColor),
            _buildPayoutsTab(borderColor),
            _buildConfigTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewTab(Color borderColor) {
    if (_isLoadingOverview && _overview == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accent),
      );
    }

    if (_overviewError != null && _overview == null) {
      return _ErrorState(
        message: _overviewError!,
        onRetry: _loadOverview,
      );
    }

    final data = _overview!;

    return RefreshIndicator(
      color: AppColors.accent,
      backgroundColor: AppColors.surface,
      onRefresh: _loadOverview,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          Row(
            children: [
              Expanded(
                child: _OverviewMetricCard(
                  label: 'Active (24h)',
                  value: '${data.active24h}',
                  subtitle: '7d: ${data.active7d} • Total: ${data.totalUsers}',
                  borderColor: borderColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _OverviewMetricCard(
                  label: 'Platform Profit',
                  value: formatInrFromPaise(data.platformProfitPaise),
                  subtitle: 'Gross: ${formatInrFromPaise(data.grossRevenuePaise)}',
                  borderColor: borderColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _OverviewMetricCard(
                  label: 'Pending Approvals',
                  value: '${data.pendingApprovals}',
                  subtitle: 'Series unlock queue',
                  borderColor: borderColor,
                  highlightValue: data.pendingApprovals > 0
                      ? AppColors.warning
                      : null,
                  onTap: () => _tabController.animateTo(1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _OverviewMetricCard(
                  label: 'Creator Payouts',
                  value: '${data.pendingPayouts}',
                  subtitle:
                      'Unpaid: ${formatInrFromPaise(data.unpaidCreatorBalancePaise)}',
                  borderColor: borderColor,
                  highlightValue:
                      data.pendingPayouts > 0 ? AppColors.accent : null,
                  onTap: () => _tabController.animateTo(3),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildApprovalsTab(Color borderColor) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
          child: Row(
            children: [
              for (final status in const ['PENDING', 'APPROVED', 'REJECTED']) ...[
                _StatusFilterChip(
                  label: status[0] + status.substring(1).toLowerCase(),
                  selected: _requestFilter == status,
                  onTap: () {
                    if (_requestFilter == status) return;
                    HapticFeedback.selectionClick();
                    setState(() => _requestFilter = status);
                    _loadRequests();
                  },
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        Expanded(
          child: _isLoadingRequests
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.accent),
                )
              : _requestsError != null
                  ? _ErrorState(
                      message: _requestsError!,
                      onRetry: _loadRequests,
                    )
                  : _requests.isEmpty
                      ? RefreshIndicator(
                          color: AppColors.accent,
                          backgroundColor: AppColors.surface,
                          onRefresh: _loadRequests,
                          child: ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              const SizedBox(height: 120),
                              Center(
                                child: Text(
                                  'No ${_requestFilter.toLowerCase()} unlock requests',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          color: AppColors.accent,
                          backgroundColor: AppColors.surface,
                          onRefresh: _loadRequests,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                            itemCount: _requests.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final req = _requests[index];
                              return _AdminApprovalCard(
                                request: req,
                                borderColor: borderColor,
                                onApprove: req.isPending
                                    ? () => _approveRequest(req)
                                    : null,
                                onReject: req.isPending
                                    ? () => _rejectRequest(req)
                                    : null,
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }

  Widget _buildCreatorsPricingTab(Color borderColor) {
    final filtered = _creatorsPricing.where((item) {
      switch (_pricingFilter) {
        case _CreatorPricingFilter.all:
          return true;
        case _CreatorPricingFilter.custom:
          return item.isCustomPrice;
        case _CreatorPricingFilter.defaultOnly:
          return !item.isCustomPrice;
      }
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
          child: Row(
            children: [
              _StatusFilterChip(
                label: 'All',
                selected: _pricingFilter == _CreatorPricingFilter.all,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _pricingFilter = _CreatorPricingFilter.all);
                },
              ),
              const SizedBox(width: 8),
              _StatusFilterChip(
                label: 'Custom Priced',
                selected: _pricingFilter == _CreatorPricingFilter.custom,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _pricingFilter = _CreatorPricingFilter.custom);
                },
              ),
              const SizedBox(width: 8),
              _StatusFilterChip(
                label: 'Default',
                selected: _pricingFilter == _CreatorPricingFilter.defaultOnly,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(
                    () => _pricingFilter = _CreatorPricingFilter.defaultOnly,
                  );
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: _isLoadingCreators
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.accent),
                )
              : _creatorsError != null
                  ? _ErrorState(
                      message: _creatorsError!,
                      onRetry: _loadCreatorsPricing,
                    )
                  : filtered.isEmpty
                      ? RefreshIndicator(
                          color: AppColors.accent,
                          backgroundColor: AppColors.surface,
                          onRefresh: _loadCreatorsPricing,
                          child: ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: const [
                              SizedBox(height: 120),
                              Center(
                                child: Text(
                                  'No creator series found',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          color: AppColors.accent,
                          backgroundColor: AppColors.surface,
                          onRefresh: _loadCreatorsPricing,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              return _CreatorPricingCard(
                                item: filtered[index],
                                borderColor: borderColor,
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }

  Widget _buildPayoutsTab(Color borderColor) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
          child: Row(
            children: [
              for (final status in const ['PENDING', 'PAID', 'REJECTED']) ...[
                _StatusFilterChip(
                  label: status[0] + status.substring(1).toLowerCase(),
                  selected: _payoutFilter == status,
                  onTap: () {
                    if (_payoutFilter == status) return;
                    HapticFeedback.selectionClick();
                    setState(() => _payoutFilter = status);
                    _loadPayouts();
                  },
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        Expanded(
          child: _isLoadingPayouts
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.accent),
                )
              : _payoutsError != null
                  ? _ErrorState(
                      message: _payoutsError!,
                      onRetry: _loadPayouts,
                    )
                  : _payouts.isEmpty
                      ? RefreshIndicator(
                          color: AppColors.accent,
                          backgroundColor: AppColors.surface,
                          onRefresh: _loadPayouts,
                          child: ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              const SizedBox(height: 120),
                              Center(
                                child: Text(
                                  'No ${_payoutFilter.toLowerCase()} creator payouts',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          color: AppColors.accent,
                          backgroundColor: AppColors.surface,
                          onRefresh: _loadPayouts,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                            itemCount: _payouts.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final payout = _payouts[index];
                              return _AdminPayoutCard(
                                payout: payout,
                                borderColor: borderColor,
                                onCopyUpi: () => _copyUpiId(payout.upiId),
                                onMarkPaid: payout.isPending
                                    ? () => _markPayoutPaid(payout)
                                    : null,
                                onReject: payout.isPending
                                    ? () => _rejectPayout(payout)
                                    : null,
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }

  Widget _buildConfigTab() {
    if (_isLoadingConfig) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accent),
      );
    }

    if (_configError != null && _upiIdController.text.isEmpty) {
      return _ErrorState(
        message: _configError!,
        onRetry: _loadConfig,
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      child: Form(
        key: _configFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Global Pricing & Revenue Rules',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Changes apply immediately across checkout and Creator Studio.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _freeLimitController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: const InputDecoration(
                      labelText: 'Free Chapter Limit',
                      filled: true,
                      fillColor: AppColors.surface,
                    ),
                    validator: _validateNonNegativeInt,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _unlockPriceController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: const InputDecoration(
                      labelText: 'Default Price (₹)',
                      filled: true,
                      fillColor: AppColors.surface,
                    ),
                    validator: _validatePositiveInt,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _upiIdController,
              keyboardType: TextInputType.emailAddress,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(
                labelText: 'Platform UPI ID',
                hintText: 'merchant@upi',
                filled: true,
                fillColor: AppColors.surface,
              ),
              validator: (val) {
                final trimmed = val?.trim() ?? '';
                if (trimmed.isEmpty || !trimmed.contains('@')) {
                  return 'Enter a valid UPI ID';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _payeeNameController,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(
                labelText: 'Payee Name',
                hintText: 'FlipLeaf',
                filled: true,
                fillColor: AppColors.surface,
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Payee name is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _creatorShareController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: const InputDecoration(
                      labelText: 'Creator Revenue Share (%)',
                      filled: true,
                      fillColor: AppColors.surface,
                    ),
                    validator: (val) {
                      final parsed = int.tryParse(val?.trim() ?? '');
                      if (parsed == null || parsed < 0 || parsed > 100) {
                        return '0 to 100';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _minPayoutController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: const InputDecoration(
                      labelText: 'Min Payout (₹)',
                      filled: true,
                      fillColor: AppColors.surface,
                    ),
                    validator: _validatePositiveInt,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _minMangaPriceController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: const InputDecoration(
                      labelText: 'Min Manga Price (₹)',
                      filled: true,
                      fillColor: AppColors.surface,
                    ),
                    validator: _validatePositiveInt,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _maxMangaPriceController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: const InputDecoration(
                      labelText: 'Max Manga Price (₹)',
                      filled: true,
                      fillColor: AppColors.surface,
                    ),
                    validator: _validatePositiveInt,
                  ),
                ),
              ],
            ),
            if (_configError != null) ...[
              const SizedBox(height: 14),
              Text(
                _configError!,
                style: const TextStyle(
                  color: AppColors.danger,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isSavingConfig ? null : _saveConfig,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isSavingConfig
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.4,
                        ),
                      )
                    : const Text(
                        'Save Changes',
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

  static String? _validatePositiveInt(String? val) {
    final parsed = int.tryParse(val?.trim() ?? '');
    if (parsed == null || parsed <= 0) {
      return 'Must be > 0';
    }
    return null;
  }

  static String? _validateNonNegativeInt(String? val) {
    final parsed = int.tryParse(val?.trim() ?? '');
    if (parsed == null || parsed < 0) {
      return 'Invalid number';
    }
    return null;
  }
}

class _OverviewMetricCard extends StatelessWidget {
  const _OverviewMetricCard({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.borderColor,
    this.highlightValue,
    this.onTap,
  });

  final String label;
  final String value;
  final String subtitle;
  final Color borderColor;
  final Color? highlightValue;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: highlightValue ?? AppColors.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 11.5,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusFilterChip extends StatelessWidget {
  const _StatusFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.accent : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? AppColors.accent
                : Colors.white.withValues(alpha: 0.08),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.textSecondary,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _AdminApprovalCard extends StatelessWidget {
  const _AdminApprovalCard({
    required this.request,
    required this.borderColor,
    this.onApprove,
    this.onReject,
  });

  final AdminPaymentRequest request;
  final Color borderColor;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  request.mangaTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatInrFromPaise(request.amountPaise),
                style: const TextStyle(
                  color: AppColors.accent,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            request.userDisplayLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            formatShortTimestamp(request.createdAt),
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 11.5,
            ),
          ),
          if (request.isRejected && request.rejectionReason != null) ...[
            const SizedBox(height: 8),
            Text(
              'Rejected: ${request.rejectionReason}',
              style: const TextStyle(
                color: AppColors.danger,
                fontSize: 12.5,
              ),
            ),
          ],
          if (request.isPending) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onReject,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: BorderSide(
                        color: AppColors.danger.withValues(alpha: 0.45),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      minimumSize: const Size(0, 40),
                    ),
                    child: const Text(
                      'Reject',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onApprove,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.black,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      minimumSize: const Size(0, 40),
                    ),
                    child: const Text(
                      'Approve',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CreatorPricingCard extends StatelessWidget {
  const _CreatorPricingCard({
    required this.item,
    required this.borderColor,
  });

  final AdminCreatorMangaPricing item;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final badgeLabel =
        '${formatInrFromPaise(item.effectivePricePaise)} ${item.isCustomPrice ? 'Custom' : 'Default'}';
    final creatorLine =
        (item.creatorName != null && item.creatorName!.isNotEmpty)
            ? '${item.creatorName} • ${item.creatorEmail}'
            : item.creatorEmail;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.mangaTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: item.isCustomPrice
                      ? AppColors.accentMuted
                      : AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(
                    color: item.isCustomPrice
                        ? AppColors.accent
                        : AppColors.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (creatorLine.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              creatorLine,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12.5,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            '${item.freeChapterLimit} free ch • ${item.unlocksCount} unlocks • Creator earned ${formatInrFromPaise(item.creatorEarningsPaise)}',
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminPayoutCard extends StatelessWidget {
  const _AdminPayoutCard({
    required this.payout,
    required this.borderColor,
    required this.onCopyUpi,
    this.onMarkPaid,
    this.onReject,
  });

  final AdminPayoutRequest payout;
  final Color borderColor;
  final VoidCallback onCopyUpi;
  final VoidCallback? onMarkPaid;
  final VoidCallback? onReject;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  payout.creatorEmail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatInrFromPaise(payout.amountPaise),
                style: const TextStyle(
                  color: AppColors.accent,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  payout.upiId,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onCopyUpi,
                icon: const Icon(Icons.copy_rounded, size: 14),
                label: const Text(
                  'Copy UPI',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.accent,
                  minimumSize: const Size(0, 30),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            formatShortTimestamp(payout.createdAt),
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 11.5,
            ),
          ),
          if (payout.isRejected && payout.rejectionReason != null) ...[
            const SizedBox(height: 8),
            Text(
              'Rejected: ${payout.rejectionReason}',
              style: const TextStyle(
                color: AppColors.danger,
                fontSize: 12.5,
              ),
            ),
          ],
          if (payout.isPending) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onReject,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: BorderSide(
                        color: AppColors.danger.withValues(alpha: 0.45),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      minimumSize: const Size(0, 40),
                    ),
                    child: const Text(
                      'Reject',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onMarkPaid,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.black,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      minimumSize: const Size(0, 40),
                    ),
                    child: const Text(
                      'Mark Paid',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 14),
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
      ),
    );
  }
}
