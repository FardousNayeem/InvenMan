import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:invenman/app/providers/privacy_provider.dart';
import 'package:invenman/app/providers/theme_provider.dart';
import 'package:invenman/components/home/app_bottom_nav.dart';
import 'package:invenman/components/home/home_drawer.dart';
import 'package:invenman/screens/analytics_screen.dart';
import 'package:invenman/screens/settings_screen.dart';
import 'package:invenman/screens/shop_profile_screen.dart';
import 'package:invenman/screens/historyscreen.dart';
import 'package:invenman/screens/installmentsscreen.dart';
import 'package:invenman/screens/inventoryscreen.dart';
import 'package:invenman/screens/salesscreen.dart';
import 'package:invenman/theme/app_ui.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const int _analyticsTab = 3;

  int _currentIndex = 0;
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  /// Analytics reads every sale, so it is built only once first opened.
  bool _analyticsOpened = false;

  void _selectTab(int index) {
    if (_currentIndex == index) return;
    setState(() {
      _currentIndex = index;
      if (index == _analyticsTab) _analyticsOpened = true;
    });
  }

  Future<void> _onDrawerSelected(int index) async {
    final navigator = Navigator.of(context);
    _scaffoldKey.currentState?.closeEndDrawer();

    if (index < homeTabs.length) {
      _selectTab(index);
      return;
    }

    final Widget page = index == homeTabs.length
        ? const ShopProfileScreen()
        : const SettingsScreen();
    await navigator.push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final privacyProvider = context.watch<PrivacyProvider>();
    final isDark = themeProvider.isDarkIn(context);
    final hideSensitive = privacyProvider.hideSensitiveValues;
    final cs = Theme.of(context).colorScheme;
    final width = MediaQuery.of(context).size.width;
    final isCompactHeader = width < 560;

    // Pages stay mounted and reload on DataChanges themselves, so search
    // text, sort and scroll survive an edit elsewhere.
    final screens = [
      const InventoryPage(),
      const SalesPage(),
      const InstallmentsPage(),
      _analyticsOpened ? const AnalyticsPage() : const SizedBox.shrink(),
      const HistoryPage(),
    ];

    final pageMeta = homeTabs[_currentIndex];

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: cs.surface,
      endDrawer: HomeDrawer(
        selectedIndex: _currentIndex,
        onSelected: _onDrawerSelected,
      ),
      appBar: AppBar(
        titleSpacing: isCompactHeader ? 12 : 16,
        // The menu lives on the right; stop AppBar adding its own end-drawer
        // button so ours stays styled with the other header buttons.
        automaticallyImplyActions: false,
        toolbarHeight: isCompactHeader ? 72 : 82,
        title: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.0, 0.08),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            );
          },
          child: Row(
            key: ValueKey(_currentIndex),
            children: [
              if (!isCompactHeader) ...[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppUi.innerRadius),
                    border: Border.all(color: cs.outlineVariant),
                  ),
                  child: Icon(
                    pageMeta.icon,
                    size: 20,
                    color: cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pageMeta.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isCompactHeader ? 18.5 : 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: isCompactHeader ? -0.4 : -0.55,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      pageMeta.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isCompactHeader ? 11.2 : 12.2,
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          _HeaderButton(
            compact: isCompactHeader,
            tooltip: hideSensitive
                ? 'Show prices and customers'
                : 'Hide prices and customers',
            onPressed: () async {
              final wasHidden = hideSensitive;
              await privacyProvider.toggleSensitiveVisibility();

              if (!context.mounted) return;

              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text(
                      wasHidden
                          ? 'Prices and customers shown.'
                          : 'Prices and customers hidden.',
                    ),
                  ),
                );
            },
            icon: _SwapIcon(
              icon: hideSensitive
                  ? Icons.visibility_off_rounded
                  : Icons.visibility_rounded,
              state: hideSensitive,
              compact: isCompactHeader,
            ),
          ),
          _HeaderButton(
            compact: isCompactHeader,
            tooltip: isDark ? 'Light theme' : 'Dark theme',
            onPressed: () => themeProvider.toggleTheme(context),
            icon: _SwapIcon(
              icon: isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              state: isDark,
              compact: isCompactHeader,
            ),
          ),
          _HeaderButton(
            compact: isCompactHeader,
            tooltip: 'Settings',
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
            icon: Icon(Icons.settings_rounded, size: isCompactHeader ? 19 : 21),
          ),
          // Opens the end drawer; sits to the right of Settings.
          _HeaderButton(
            compact: isCompactHeader,
            tooltip: 'Menu',
            shadow: false,
            rightPadding: isCompactHeader ? 10 : 12,
            onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
            icon: Icon(Icons.menu_rounded, size: isCompactHeader ? 19 : 21),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: IndexedStack(index: _currentIndex, children: screens),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppUi.cardRadius),
            boxShadow: AppUi.shellShadow,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppUi.cardRadius),
            child: AppBottomNav(
              selectedIndex: _currentIndex,
              onSelected: _selectTab,
              items: [
                for (final page in homeTabs)
                  AppNavItem(
                    label: page.title,
                    icon: page.outlinedIcon,
                    selectedIcon: page.icon,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderButton extends StatelessWidget {
  final bool compact;
  final String tooltip;
  final VoidCallback onPressed;
  final Widget icon;
  final bool shadow;
  final double? rightPadding;

  const _HeaderButton({
    required this.compact,
    required this.tooltip,
    required this.onPressed,
    required this.icon,
    this.shadow = true,
    this.rightPadding,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final size = compact ? 38.0 : 42.0;

    Widget button = SizedBox(
      width: size,
      height: size,
      child: IconButton.filledTonal(
        tooltip: tooltip,
        style: IconButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: cs.surfaceContainerHighest,
          foregroundColor: cs.onSurface,
        ),
        onPressed: onPressed,
        icon: icon,
      ),
    );
    if (shadow) {
      button = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(compact ? 14 : 16),
          boxShadow: AppUi.softShadow,
        ),
        child: button,
      );
    }
    return Padding(
      padding: EdgeInsets.only(right: rightPadding ?? (compact ? 6 : 8)),
      child: button,
    );
  }
}

/// Icon that scales between two states, for the privacy and theme toggles.
class _SwapIcon extends StatelessWidget {
  final IconData icon;
  final bool state;
  final bool compact;

  const _SwapIcon({
    required this.icon,
    required this.state,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      transitionBuilder: (child, animation) =>
          ScaleTransition(scale: animation, child: child),
      child: Icon(icon, size: compact ? 19 : 21, key: ValueKey(state)),
    );
  }
}
