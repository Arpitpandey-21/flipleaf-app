import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:emanga_app/Category/category.dart';
import 'package:emanga_app/Category/search_page.dart';
import 'package:emanga_app/Creator/creator_studio_screen.dart';
import 'package:emanga_app/Profile/login.dart';
import 'package:emanga_app/Profile/profile.dart';
import 'package:emanga_app/Screen/home_screen.dart';
import 'package:emanga_app/Screen/setting.dart';
import 'package:emanga_app/Screen/wishlist.dart';
import 'package:emanga_app/core/app_theme.dart';
import 'package:emanga_app/services/catalog_store.dart';
import 'package:emanga_app/services/library_store.dart';
import 'package:emanga_app/services/session_controller.dart';

class App extends StatefulWidget {
  const App({
    super.key,
    this.initialIndex = 0,
    this.initialLibraryTab = 0,
  });

  final int initialIndex;
  final int initialLibraryTab;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late int currentIndex;
  late final ValueNotifier<int> _libraryTabNotifier;

  @override
  void initState() {
    super.initState();
    currentIndex = widget.initialIndex.clamp(0, 3);
    _libraryTabNotifier = ValueNotifier<int>(
      widget.initialLibraryTab.clamp(0, 2),
    );
    SessionController.instance.init();
    LibraryStore.instance.init();
    CatalogStore.instance.load();
  }

  @override
  void dispose() {
    _libraryTabNotifier.dispose();
    super.dispose();
  }

  void goHome() => _selectTab(0);
  void goCategory() => _selectTab(1);

  void goLibrary({int subTab = 0}) {
    _libraryTabNotifier.value = subTab.clamp(0, 2);
    _selectTab(2);
  }

  void openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const Setting()),
    );
  }

  void openSearch() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SearchPage()),
    );
  }

  Future<void> openCreatorStudio() async {
    HapticFeedback.lightImpact();
    final session = SessionController.instance;
    if (!session.isLoggedIn) {
      final signedIn = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => const LoginPage(),
        ),
      );
      if (signedIn != true || !mounted) return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CreatorStudioScreen()),
    );
    if (mounted) {
      SessionController.instance.refresh();
    }
  }

  void _showNotificationsSheet() {
    HapticFeedback.lightImpact();
    final history = LibraryStore.instance.history;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Updates',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                if (history.isEmpty)
                  const Text(
                    'No chapter alerts yet. Save a series or start reading to keep track of new releases.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  )
                else
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.auto_stories_outlined,
                      color: AppColors.accent,
                    ),
                    title: Text(
                      'Continue ${history.first.title}',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      history.first.progressLabel,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _selectTab(int index) {
    if (currentIndex == index) return;
    HapticFeedback.lightImpact();
    setState(() => currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(
        onSearchTap: openSearch,
        onNotificationTap: _showNotificationsSheet,
        onCategoryTap: goCategory,
        onCreatorStudioTap: openCreatorStudio,
      ),
      Category(onSearchTap: openSearch),
      Wishlist(
        onExploreTap: goCategory,
        tabIndexNotifier: _libraryTabNotifier,
      ),
      ProfileScreen(
        onOpenLibrary: () => goLibrary(subTab: 0),
        onOpenHistory: () => goLibrary(subTab: 1),
        onOpenDownloads: () => goLibrary(subTab: 2),
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(index: currentIndex, children: screens),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.navBackground,
          border: Border(top: BorderSide(color: AppColors.border, width: 1)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 62,
            child: Row(
              children: [
                _navItem(
                  label: 'Home',
                  index: 0,
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                ),
                _navItem(
                  label: 'Category',
                  index: 1,
                  icon: Icons.grid_view_outlined,
                  activeIcon: Icons.grid_view_rounded,
                ),
                _navItem(
                  label: 'My Shelf',
                  index: 2,
                  icon: Icons.collections_bookmark_outlined,
                  activeIcon: Icons.collections_bookmark_rounded,
                ),
                _navItem(
                  label: 'Profile',
                  index: 3,
                  icon: Icons.person_outline_rounded,
                  activeIcon: Icons.person_rounded,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem({
    required String label,
    required int index,
    required IconData icon,
    required IconData activeIcon,
  }) {
    final selected = currentIndex == index;
    final color = selected ? AppColors.accent : AppColors.navInactive;

    return Expanded(
      child: InkResponse(
        onTap: () => _selectTab(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? activeIcon : icon, size: 23, color: color),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
