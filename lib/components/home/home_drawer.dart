import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:invenman/app/providers/shop_profile_provider.dart';
import 'package:invenman/components/home/drawer_shop_card.dart';
import 'package:invenman/components/home/github_link.dart';
import 'package:invenman/theme/app_ui.dart';

class HomeTab {
  final String title;
  final String subtitle;
  final IconData icon;
  final IconData outlinedIcon;

  const HomeTab({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.outlinedIcon,
  });
}

/// The bottom-bar tabs, in IndexedStack and drawer order.
const homeTabs = [
  HomeTab(
    title: 'Inventory',
    subtitle: 'Stock, prices and suppliers',
    icon: Icons.inventory_2_rounded,
    outlinedIcon: Icons.inventory_2_outlined,
  ),
  HomeTab(
    title: 'Sales',
    subtitle: 'What sold, to whom, and for how much',
    icon: Icons.point_of_sale_rounded,
    outlinedIcon: Icons.point_of_sale_outlined,
  ),
  HomeTab(
    title: 'Installments',
    subtitle: 'Due dates and balances',
    icon: Icons.calendar_month_rounded,
    outlinedIcon: Icons.calendar_month_outlined,
  ),
  HomeTab(
    title: 'Analytics',
    subtitle: 'Trends, forecast and best sellers',
    icon: Icons.insights_rounded,
    outlinedIcon: Icons.insights_outlined,
  ),
  HomeTab(
    title: 'History',
    subtitle: 'Every change, newest first',
    icon: Icons.history_rounded,
    outlinedIcon: Icons.history_outlined,
  ),
];

/// End drawer of the home shell. The header shows the shop name and phone
/// from ShopProfileProvider, so it updates as soon as the profile is saved.
class HomeDrawer extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const HomeDrawer({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final profile = context.watch<ShopProfileProvider>().profile;

    return NavigationDrawer(
      selectedIndex: selectedIndex,
      onDestinationSelected: onSelected,
      backgroundColor: cs.surfaceContainerLow,
      footer: const GithubLink(),
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppUi.controlRadius),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          // Index homeTabs.length is the Shop profile entry below.
          child: DrawerShopCard(
            profile: profile,
            onTap: () => onSelected(homeTabs.length),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 28),
          child: Divider(height: 1),
        ),
        const SizedBox(height: 8),
        for (final page in homeTabs)
          NavigationDrawerDestination(
            icon: Icon(page.outlinedIcon),
            selectedIcon: Icon(page.icon),
            label: Text(page.title),
          ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 28, vertical: 8),
          child: Divider(height: 1),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.storefront_outlined),
          label: Text('Shop profile'),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.settings_outlined),
          label: Text('Settings'),
        ),
      ],
    );
  }
}
