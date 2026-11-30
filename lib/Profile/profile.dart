import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:emanga_app/Creator/creator_studio_screen.dart';
import 'package:emanga_app/Manga/reader_screen.dart';
import 'package:emanga_app/Profile/login.dart';
import 'package:emanga_app/Screen/setting.dart';
import 'package:emanga_app/core/app_theme.dart';
import 'package:emanga_app/core/brand_mark.dart';
import 'package:emanga_app/core/cover_art.dart';
import 'package:emanga_app/screens/admin_payments_screen.dart';
import 'package:emanga_app/services/library_store.dart';
import 'package:emanga_app/services/session_controller.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    this.onOpenLibrary,
    this.onOpenHistory,
    this.onOpenDownloads,
  });

  final VoidCallback? onOpenLibrary;
  final VoidCallback? onOpenHistory;
  final VoidCallback? onOpenDownloads;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final SessionController _session = SessionController.instance;
  final LibraryStore _library = LibraryStore.instance;

  @override
  void initState() {
    super.initState();
    _session.init();
    _library.init();
  }

  Future<void> _openAuth({required bool registerMode}) async {
    HapticFeedback.lightImpact();
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LoginPage(initialRegisterMode: registerMode),
      ),
    );
    if (mounted) {
      await _session.refresh();
    }
  }

  void _openSettings() {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const Setting()),
    );
  }

  Future<void> _openCreatorStudio() async {
    HapticFeedback.lightImpact();
    if (!_session.isLoggedIn) {
      final signedIn = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
      if (signedIn != true || !mounted) return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CreatorStudioScreen()),
    );
    if (mounted) {
      await _session.refresh();
    }
  }

  void _resumeLatest(ReadingHistoryEntry entry) {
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

  Future<void> _handleLogout() async {
    HapticFeedback.lightImpact();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Sign out?',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: const Text(
          'Your saved series and downloaded chapters on this device will stay right where they are.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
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
              'Sign out',
              style: TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    await _session.logout();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_session, _library]),
      builder: (context, _) {
        final user = _session.user;
        final isLoggedIn = _session.isLoggedIn && user != null;
        final savedCount = _library.savedManga.length;
        final history = _library.history;
        final historyCount = history.length;
        final downloadCount = _library.downloads.length;
        final latestRead = history.isNotEmpty ? history.first : null;

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            bottom: false,
            child: !_session.isInitialized
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.accent,
                      strokeWidth: 2.5,
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _session.refresh,
                    color: AppColors.accent,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 36),
                      children: [
                        // Top Bar
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 14, 10, 8),
                          child: Row(
                            children: [
                              const Text(
                                'Profile',
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 25,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                onPressed: _openSettings,
                                icon: const Icon(
                                  Icons.settings_outlined,
                                  color: AppColors.textPrimary,
                                  size: 22,
                                ),
                                tooltip: 'Settings',
                              ),
                            ],
                          ),
                        ),

                        // Signed-in Header or Guest Reader Pass
                        if (isLoggedIn)
                          _buildSignedInSection(
                            handle: user.displayHandle,
                            initial: user.initial,
                            email: user.email,
                            roleLabel: user.roleLabel,
                            isCreator: user.isCreator,
                            savedCount: savedCount,
                            historyCount: historyCount,
                            downloadCount: downloadCount,
                          )
                        else
                          _buildSignedOutPass(),

                        // Live Continue Reading Strip (when reading history exists)
                        if (latestRead != null) ...[
                          const _SectionLabel('Currently reading'),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                            child: _LatestReadRow(
                              entry: latestRead,
                              onResume: () => _resumeLatest(latestRead),
                            ),
                          ),
                        ],

                        // Grouped Menu Sections
                        const _SectionLabel('My Shelf'),
                        _GroupedMenu(
                          children: [
                            _MenuRow(
                              icon: Icons.bookmark_border_rounded,
                              label: 'Saved series',
                              trailing: savedCount > 0 ? '$savedCount' : null,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                widget.onOpenLibrary?.call();
                              },
                            ),
                            _MenuRow(
                              icon: Icons.history_rounded,
                              label: 'Reading history',
                              trailing:
                                  historyCount > 0 ? '$historyCount' : null,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                widget.onOpenHistory?.call();
                              },
                            ),
                            _MenuRow(
                              icon: Icons.download_done_rounded,
                              label: 'Downloaded chapters',
                              trailing:
                                  downloadCount > 0 ? '$downloadCount' : null,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                widget.onOpenDownloads?.call();
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        const _SectionLabel('Publishing'),
                        _GroupedMenu(
                          children: [
                            _MenuRow(
                              icon: Icons.edit_note_rounded,
                              label: user?.isCreator == true
                                  ? 'Creator Studio'
                                  : 'Publish Manga',
                              trailing: user?.isCreator == true
                                  ? 'Active'
                                  : 'Get started',
                              onTap: _openCreatorStudio,
                            ),
                          ],
                        ),
                        if (user?.isAdmin == true) ...[
                          const SizedBox(height: 18),
                          const _SectionLabel('Admin'),
                          _GroupedMenu(
                            children: [
                              _MenuRow(
                                icon: Icons.verified_user_outlined,
                                label: 'Admin Console',
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const AdminPaymentsScreen(),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 18),

                        const _SectionLabel('App'),
                        _GroupedMenu(
                          children: [
                            _MenuRow(
                              icon: Icons.tune_rounded,
                              label: 'Preferences & settings',
                              onTap: _openSettings,
                            ),
                            if (isLoggedIn)
                              _MenuRow(
                                icon: Icons.logout_rounded,
                                label: 'Sign out',
                                color: AppColors.danger,
                                showChevron: false,
                                onTap: _handleLogout,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
          ),
        );
      },
    );
  }

  Widget _buildSignedInSection({
    required String handle,
    required String initial,
    required String email,
    required String roleLabel,
    required bool isCreator,
    required int savedCount,
    required int historyCount,
    required int downloadCount,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.surfaceElevated,
                  border: Border.all(
                    color: isCreator
                        ? AppColors.accent.withValues(alpha: 0.65)
                        : AppColors.border,
                    width: 1.5,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            handle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (isCreator) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentMuted,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              roleLabel.toUpperCase(),
                              style: const TextStyle(
                                color: AppColors.accent,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (email.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 3-Column Shelf Snapshot Strip
          Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: [
                  _SnapshotStat(
                    value: '$savedCount',
                    label: 'Saved',
                    onTap: () => widget.onOpenLibrary?.call(),
                  ),
                  const _StatDivider(),
                  _SnapshotStat(
                    value: '$historyCount',
                    label: 'In History',
                    onTap: () => widget.onOpenHistory?.call(),
                  ),
                  const _StatDivider(),
                  _SnapshotStat(
                    value: '$downloadCount',
                    label: 'Downloaded',
                    onTap: () => widget.onOpenDownloads?.call(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSignedOutPass() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const FlipLeafEmblem(size: 40, borderRadius: 10),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Keep your shelf in sync',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Your personal Flip·Leaf manga pass',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const _PassPerk(
            icon: Icons.bookmark_border_rounded,
            text: 'Save your favorite series to My Shelf',
          ),
          const SizedBox(height: 8),
          const _PassPerk(
            icon: Icons.download_for_offline_outlined,
            text: 'Download chapters to your device',
          ),
          const SizedBox(height: 8),
          const _PassPerk(
            icon: Icons.edit_note_rounded,
            text: 'Create & share your own stories in Studio',
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              onPressed: () => _openAuth(registerMode: false),
              child: const Text(
                'Sign in',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton(
              onPressed: () => _openAuth(registerMode: true),
              child: const Text(
                'Create an account',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PassPerk extends StatelessWidget {
  const _PassPerk({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: AppColors.accent),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}

class _SnapshotStat extends StatelessWidget {
  const _SnapshotStat({
    required this.value,
    required this.label,
    required this.onTap,
  });

  final String value;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            children: [
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 26, color: AppColors.border);
  }
}

class _LatestReadRow extends StatelessWidget {
  const _LatestReadRow({required this.entry, required this.onResume});

  final ReadingHistoryEntry entry;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onResume,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 44,
                  height: 62,
                  child: MangaCoverImage(
                    title: entry.title,
                    imageUrl: entry.coverImageUrl,
                  ),
                ),
              ),
              const SizedBox(width: 12),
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
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      entry.progressLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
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
              const Text(
                'Resume',
                style: TextStyle(
                  color: AppColors.accent,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.textMuted,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class _GroupedMenu extends StatelessWidget {
  const _GroupedMenu({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final divider = Colors.white.withValues(alpha: 0.06);
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      items.add(children[i]);
      if (i != children.length - 1) {
        items.add(Divider(height: 1, indent: 52, color: divider));
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: Column(children: items),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailing,
    this.color,
    this.showChevron = true,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final String? trailing;
  final Color? color;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final textColor = color ?? AppColors.textPrimary;
    final iconColor = color ?? AppColors.textSecondary;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 21),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: textColor,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (trailing != null) ...[
              Text(
                trailing!,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 6),
            ],
            if (showChevron)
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
