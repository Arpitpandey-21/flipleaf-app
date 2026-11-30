import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:emanga_app/Profile/login.dart';
import 'package:emanga_app/core/app_theme.dart';
import 'package:emanga_app/screens/admin_payments_screen.dart';
import 'package:emanga_app/services/library_store.dart';
import 'package:emanga_app/services/session_controller.dart';

class Setting extends StatefulWidget {
  const Setting({super.key});

  @override
  State<Setting> createState() => _SettingState();
}

class _SettingState extends State<Setting> {
  final SessionController _session = SessionController.instance;
  final LibraryStore _library = LibraryStore.instance;

  @override
  void initState() {
    super.initState();
    _session.init();
    _library.init();
  }

  void _pickLanguage() {
    const languages = ['English', 'Japanese (Romaji)', 'Hindi'];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Catalog language',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                ...languages.map((lang) {
                  final selected = _library.language == lang;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      lang,
                      style: TextStyle(
                        color: selected
                            ? AppColors.accent
                            : AppColors.textPrimary,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    trailing: selected
                        ? const Icon(Icons.check_rounded, color: AppColors.accent)
                        : null,
                    onTap: () {
                      _library.setLanguage(lang);
                      Navigator.of(ctx).pop();
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showInfoSheet(String title, String body) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  body,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _signOut() async {
    HapticFeedback.lightImpact();
    await _session.logout();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Signed out of FlipLeaf')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_session, _library]),
      builder: (context, _) {
        final user = _session.user;
        final isLoggedIn = _session.isLoggedIn && user != null;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.background,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: AppColors.textPrimary,
                size: 20,
              ),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            title: const Text(
              'Settings',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
            centerTitle: true,
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              _accountCard(
                isLoggedIn: isLoggedIn,
                handle: user?.displayHandle ?? 'Not signed in',
                subtitle: isLoggedIn
                    ? (user.email.isNotEmpty ? user.email : user.roleLabel)
                    : 'Sign in to sync your shelf and chapters',
                initial: user?.initial,
                onTap: () {
                  if (isLoggedIn) {
                    Navigator.of(context).maybePop();
                  } else {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const LoginPage(),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: 24),
              const _SectionTitle('Reading & alerts'),
              const SizedBox(height: 8),
              _group([
                _switchTile(
                  icon: Icons.notifications_none_rounded,
                  title: 'Chapter updates',
                  subtitle: 'Notify when saved series add new chapters',
                  value: _library.notificationsEnabled,
                  onChanged: _library.setNotificationsEnabled,
                ),
                _switchTile(
                  icon: Icons.fullscreen_rounded,
                  title: 'Auto-hide reader bar',
                  subtitle: 'Hide the top bar while scrolling pages',
                  value: _library.autoHideReaderChrome,
                  onChanged: _library.setAutoHideReaderChrome,
                ),
                _navTile(
                  icon: Icons.language_rounded,
                  title: 'Language',
                  trailing: _library.language,
                  onTap: _pickLanguage,
                ),
              ]),
              if (isLoggedIn && user.isAdmin) ...[
                const SizedBox(height: 24),
                const _SectionTitle('Admin'),
                const SizedBox(height: 8),
                _group([
                  _navTile(
                    icon: Icons.verified_user_outlined,
                    title: 'Admin Console',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AdminPaymentsScreen(),
                        ),
                      );
                    },
                  ),
                ]),
              ],
              const SizedBox(height: 24),
              const _SectionTitle('Support'),
              const SizedBox(height: 8),
              _group([
                _navTile(
                  icon: Icons.help_outline_rounded,
                  title: 'Help center',
                  onTap: () => _showInfoSheet(
                    'Help center',
                    'Having trouble loading chapters? Check that your FlipLeaf server is running and that you are signed in before opening chapter PDFs.',
                  ),
                ),
                _navTile(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Privacy policy',
                  onTap: () => _showInfoSheet(
                    'Privacy',
                    'Your authentication token is stored in encrypted device storage. Saved series and reading history stay local on your device unless synced with your account.',
                  ),
                ),
                _navTile(
                  icon: Icons.info_outline_rounded,
                  title: 'About FlipLeaf',
                  onTap: () => _showInfoSheet(
                    'About FlipLeaf',
                    'FlipLeaf v1.0.0 — A focused manga reading room built for clean chapter browsing and distraction-free reading.',
                  ),
                ),
              ]),
              if (isLoggedIn) ...[
                const SizedBox(height: 26),
                SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed: _signOut,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: AppColors.danger),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Sign out',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              const Center(
                child: Text(
                  'Flip·Leaf v1.0.0',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _accountCard({
    required bool isLoggedIn,
    required String handle,
    required String subtitle,
    required String? initial,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: isLoggedIn
                  ? AppColors.accentMuted
                  : AppColors.surfaceElevated,
              child: initial != null
                  ? Text(
                      initial,
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    )
                  : const Icon(
                      Icons.person_outline_rounded,
                      color: AppColors.textSecondary,
                      size: 24,
                    ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    handle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }

  Widget _group(List<Widget> children) {
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      items.add(children[i]);
      if (i != children.length - 1) {
        items.add(const Divider(height: 1, color: AppColors.border));
      }
    }
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: Column(children: items),
    );
  }

  Widget _switchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      secondary: Icon(icon, color: AppColors.textSecondary),
      title: Text(
        title,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 14.5,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 12,
        ),
      ),
      value: value,
      onChanged: onChanged,
      activeThumbColor: AppColors.accent,
    );
  }

  Widget _navTile({
    required IconData icon,
    required String title,
    String? trailing,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: AppColors.textSecondary),
      title: Text(
        title,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 14.5,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailing != null)
            Text(
              trailing,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          const SizedBox(width: 4),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textMuted,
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
        color: AppColors.textMuted,
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.4,
      ),
    );
  }
}
