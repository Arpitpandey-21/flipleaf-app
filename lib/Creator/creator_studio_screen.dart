import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:emanga_app/Creator/create_manga_screen.dart';
import 'package:emanga_app/Creator/manage_series_screen.dart';
import 'package:emanga_app/Model/manga_model.dart';
import 'package:emanga_app/Model/payment_models.dart';
import 'package:emanga_app/Widgets/creator_price_sheet.dart';
import 'package:emanga_app/core/app_theme.dart';
import 'package:emanga_app/core/cover_art.dart';
import 'package:emanga_app/core/currency_format.dart';
import 'package:emanga_app/screens/creator_revenue_screen.dart';
import 'package:emanga_app/services/api_client.dart';
import 'package:emanga_app/services/creator_service.dart';
import 'package:emanga_app/services/session_controller.dart';

class CreatorStudioScreen extends StatefulWidget {
  const CreatorStudioScreen({super.key});

  @override
  State<CreatorStudioScreen> createState() => _CreatorStudioScreenState();
}

class _CreatorStudioScreenState extends State<CreatorStudioScreen> {
  final ApiClient _apiClient = ApiClient();
  final CreatorService _creatorService = CreatorService();
  final SessionController _session = SessionController.instance;

  bool _isCheckingSession = true;
  bool _isCreatorOrAdmin = false;

  // Onboarding state
  bool _acceptedTerms = false;
  bool _isActivating = false;
  String? _activationError;

  // Studio series list state
  bool _isLoadingSeries = false;
  String? _seriesError;
  List<MangaModel> _mySeries = [];
  CreatorRevenueSummary? _revenueSummary;

  @override
  void initState() {
    super.initState();
    _loadRoleAndSeries();
  }

  Future<void> _loadRoleAndSeries() async {
    setState(() => _isCheckingSession = true);
    final session = await _apiClient.getUserSession();
    final role = (session['role'] ?? 'ROLE_USER').trim();
    final hasAccess = role == 'ROLE_CREATOR' || role == 'ROLE_ADMIN';

    if (!mounted) return;
    setState(() {
      _isCreatorOrAdmin = hasAccess;
      _isCheckingSession = false;
    });

    if (hasAccess) {
      await _fetchMySeries();
    }
  }

  Future<void> _fetchMySeries() async {
    setState(() {
      _isLoadingSeries = true;
      _seriesError = null;
    });

    try {
      final list = await _creatorService.fetchMyManga();
      CreatorRevenueSummary? revenue;
      try {
        revenue = await _creatorService.fetchRevenue();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _mySeries = list;
        _revenueSummary = revenue ?? _revenueSummary;
        _isLoadingSeries = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingSeries = false;
        _seriesError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _activateCreator() async {
    if (!_acceptedTerms || _isActivating) return;
    HapticFeedback.lightImpact();

    setState(() {
      _isActivating = true;
      _activationError = null;
    });

    try {
      final user = await _creatorService.becomeCreator();
      await _session.refresh();
      if (!mounted) return;

      setState(() {
        _isActivating = false;
        _isCreatorOrAdmin = user.isCreator;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Creator account activated. You can now publish series.'),
        ),
      );
      await _fetchMySeries();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isActivating = false;
        _activationError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _openCreateSeries() async {
    HapticFeedback.lightImpact();
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const CreateMangaScreen()),
    );
    if (created == true && mounted) {
      await _fetchMySeries();
    }
  }

  Future<void> _openEarnings() async {
    HapticFeedback.lightImpact();
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CreatorRevenueScreen()),
    );
    if (mounted) {
      await _fetchMySeries();
    }
  }

  Future<void> _openSetPrice(MangaModel manga, CreatorMangaEarning? earning) async {
    HapticFeedback.selectionClick();
    final summary = _revenueSummary;
    final defaultPriceInr = summary != null ? summary.defaultPricePaise ~/ 100 : 15;
    final defaultFreeLimit = summary?.defaultFreeChapterLimit ?? 15;

    final updated = await showCreatorPriceSheet(
      context,
      mangaId: manga.id,
      mangaTitle: manga.title,
      initialUseDefault: !(earning?.isCustomPrice ?? false),
      defaultPriceInr: defaultPriceInr,
      defaultFreeChapterLimit: defaultFreeLimit,
      initialCustomPriceInr:
          earning != null ? earning.effectivePricePaise ~/ 100 : null,
      initialFreeChapterLimit: earning?.freeChapterLimit,
      minPriceInr: summary?.minMangaPriceInr ?? 5,
      maxPriceInr: summary?.maxMangaPriceInr ?? 499,
    );

    if (updated && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Updated pricing for ${manga.title}')),
      );
      await _fetchMySeries();
    }
  }

  Future<void> _openManageSeries(
    MangaModel manga, {
    bool openUploadOnStart = false,
  }) async {
    HapticFeedback.lightImpact();
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ManageSeriesScreen(
          manga: manga,
          openUploadOnStart: openUploadOnStart,
        ),
      ),
    );
    if (changed == true && mounted) {
      await _fetchMySeries();
    }
  }

  @override
  Widget build(BuildContext context) {
    final dividerColor = Colors.white.withValues(alpha: 0.08);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textPrimary,
            size: 19,
          ),
          tooltip: 'Back',
        ),
        title: Text(
          _isCreatorOrAdmin ? 'Creator Studio' : 'Publish on FlipLeaf',
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: false,
        actions: [
          if (!_isCheckingSession && _isCreatorOrAdmin) ...[
            TextButton(
              onPressed: _openEarnings,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
              ),
              child: const Text(
                'Earnings',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton.icon(
                onPressed: _openCreateSeries,
                icon: const Icon(Icons.add_rounded, size: 19),
                label: const Text(
                  'New Series',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.accent,
                ),
              ),
            ),
          ],
        ],
      ),
      body: SafeArea(
        child: _isCheckingSession
            ? const Center(
                child: CircularProgressIndicator(
                  color: AppColors.accent,
                  strokeWidth: 2.5,
                ),
              )
            : _isCreatorOrAdmin
                ? _buildStudioHub(dividerColor)
                : _buildOnboardingView(dividerColor),
      ),
    );
  }

  Widget _buildOnboardingView(Color dividerColor) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              const Text(
                'Share your manga with readers',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Activate creator tools on your account to upload series, cover artwork, and PDF chapters.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 24),
              Divider(height: 1, color: dividerColor),
              const _RuleRow(
                number: '01',
                title: 'Original & 12+ friendly',
                detail:
                    'Publish stories you created or hold rights to, and keep content suitable for readers aged 12+.',
              ),
              Divider(height: 1, color: dividerColor),
              const _RuleRow(
                number: '02',
                title: 'Clean cover artwork',
                detail:
                    'Upload a vertical 2:3 cover image in JPG, PNG, or WebP format up to 5 MB.',
              ),
              Divider(height: 1, color: dividerColor),
              const _RuleRow(
                number: '03',
                title: 'PDF chapter format',
                detail:
                    'Chapters are uploaded as PDF documents up to 50 MB for smooth page reading.',
              ),
              Divider(height: 1, color: dividerColor),
              const SizedBox(height: 20),
              InkWell(
                onTap: _isActivating
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        setState(() => _acceptedTerms = !_acceptedTerms);
                      },
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: Checkbox(
                          value: _acceptedTerms,
                          onChanged: _isActivating
                              ? null
                              : (val) {
                                  HapticFeedback.selectionClick();
                                  setState(
                                    () => _acceptedTerms = val ?? false,
                                  );
                                },
                          activeColor: AppColors.accent,
                          side: const BorderSide(color: AppColors.textSecondary),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'I confirm I own or have rights to publish this content',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_activationError != null) ...[
                const SizedBox(height: 14),
                Text(
                  _activationError!,
                  style: const TextStyle(
                    color: AppColors.danger,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed:
                  (_acceptedTerms && !_isActivating) ? _activateCreator : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.surface,
                disabledForegroundColor: AppColors.textMuted,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isActivating
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.4,
                      ),
                    )
                  : const Text(
                      'Become a Creator',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStudioHub(Color dividerColor) {
    if (_isLoadingSeries && _mySeries.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppColors.accent,
          strokeWidth: 2.5,
        ),
      );
    }

    if (_seriesError != null && _mySeries.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Could not load your series',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _seriesError!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: _fetchMySeries,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_mySeries.isEmpty) {
      return RefreshIndicator(
        onRefresh: _fetchMySeries,
        color: AppColors.accent,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(28, 96, 28, 32),
          children: [
            const Text(
              'No series yet',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Create your first series to upload cover art and publish PDF chapters.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 24),
            Center(
              child: SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _openCreateSeries,
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text(
                    'Create First Series',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchMySeries,
      color: AppColors.accent,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 6, bottom: 32),
        itemCount: _mySeries.length,
        separatorBuilder: (_, _) =>
            Divider(height: 1, indent: 20, endIndent: 20, color: dividerColor),
        itemBuilder: (context, index) {
          final manga = _mySeries[index];
          CreatorMangaEarning? earning;
          final seriesEarnings = _revenueSummary?.seriesEarnings;
          if (seriesEarnings != null) {
            for (final item in seriesEarnings) {
              if (item.mangaId == manga.id) {
                earning = item;
                break;
              }
            }
          }
          return _CreatorSeriesRow(
            manga: manga,
            earning: earning,
            onTap: () => _openManageSeries(manga),
            onAddChapter: () =>
                _openManageSeries(manga, openUploadOnStart: true),
            onSetPrice: () => _openSetPrice(manga, earning),
          );
        },
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  const _RuleRow({
    required this.number,
    required this.title,
    required this.detail,
  });

  final String number;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            number,
            style: const TextStyle(
              color: AppColors.accent,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  detail,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CreatorSeriesRow extends StatelessWidget {
  const _CreatorSeriesRow({
    required this.manga,
    required this.onTap,
    required this.onAddChapter,
    required this.onSetPrice,
    this.earning,
  });

  final MangaModel manga;
  final CreatorMangaEarning? earning;
  final VoidCallback onTap;
  final VoidCallback onAddChapter;
  final VoidCallback onSetPrice;

  @override
  Widget build(BuildContext context) {
    final status = (manga.status ?? 'ONGOING').toUpperCase();
    final isCompleted = status == 'COMPLETED';
    final chapterText = manga.chapterCount != null
        ? '${manga.chapterCount} ch'
        : null;
    final priceText = earning != null
        ? '${formatInrFromPaise(earning!.effectivePricePaise)}${earning!.isCustomPrice ? ' Custom' : ''}'
        : null;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 56,
                height: 84,
                child: MangaCoverImage(
                  title: manga.title,
                  imageUrl: manga.coverImageUrl,
                  preferPlaceholderOnError: true,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    manga.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15.5,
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
                          color: isCompleted
                              ? AppColors.success.withValues(alpha: 0.14)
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
                      if (chapterText != null)
                        Text(
                          chapterText,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      if (priceText != null)
                        Text(
                          priceText,
                          style: TextStyle(
                            color: earning!.isCustomPrice
                                ? AppColors.accent
                                : AppColors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      TextButton(
                        onPressed: onAddChapter,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          backgroundColor: AppColors.surface,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          minimumSize: const Size(0, 30),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          '+ Add Chapter',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: onSetPrice,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.accent,
                          backgroundColor: AppColors.surface,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          minimumSize: const Size(0, 30),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Set Price',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textMuted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
