import 'package:flutter/material.dart';

import 'package:invenman/components/common/media/image_gallery.dart';
import 'package:invenman/models/shop_profile.dart';
import 'package:invenman/theme/app_ui.dart';

/// Shop identity at the top of the drawer; tapping opens Shop profile.
class DrawerShopCard extends StatelessWidget {
  final ShopProfile profile;
  final VoidCallback onTap;

  const DrawerShopCard({super.key, required this.profile, required this.onTap});

  static String initials(String name) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return '';
    final letters = words.take(2).map((w) => w.characters.first).join();
    return letters.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final name = profile.shopName.trim();
    final phone = profile.phone.trim();
    final hasName = name.isNotEmpty;
    final logo = profile.logoPath;

    final subtitle = !hasName
        ? 'Add your name, logo and contact details'
        : phone.isNotEmpty
        ? phone
        : 'Shop profile';

    return Semantics(
      button: true,
      label: hasName ? '$name, open shop profile' : 'Set up your shop profile',
      excludeSemantics: true,
      child: Material(
        color: cs.surfaceContainer,
        borderRadius: BorderRadius.circular(AppUi.innerRadius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppUi.innerRadius),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                SizedBox(
                  width: 44,
                  height: 44,
                  child: logo != null && logo.trim().isNotEmpty
                      ? AppImageThumb(
                          path: logo,
                          width: 44,
                          height: 44,
                          fit: BoxFit.contain,
                          cacheWidth: 132,
                        )
                      : DecoratedBox(
                          decoration: BoxDecoration(
                            color: cs.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(
                              AppUi.controlRadius,
                            ),
                          ),
                          child: Center(
                            child: hasName
                                ? Text(
                                    initials(name),
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.3,
                                      color: cs.primary,
                                    ),
                                  )
                                : Icon(
                                    Icons.storefront_outlined,
                                    color: cs.primary,
                                  ),
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        hasName ? name : 'Set up your shop',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppUi.figure(
                          TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
