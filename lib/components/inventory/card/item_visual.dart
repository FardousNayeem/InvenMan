import 'package:flutter/material.dart';

import 'package:invenman/components/common/media/image_gallery.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/theme/app_ui.dart';

/// First photo of the item, or a flat placeholder when it has none.
class InventoryItemVisual extends StatelessWidget {
  final Item item;
  final double size;

  const InventoryItemVisual({
    super.key,
    required this.item,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final Widget child = item.imagePaths.isEmpty
        ? Center(
            child: Icon(
              Icons.inventory_2_outlined,
              size: size * 0.34,
              color: cs.onSurfaceVariant,
            ),
          )
        : Padding(
            padding: const EdgeInsets.all(5),
            child: AppImageThumb(
              path: item.imagePaths.first,
              fit: BoxFit.contain,
              radius: AppUi.innerRadius - 5,
              cacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
                  .round(),
              semanticLabel: item.name,
            ),
          );

    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppUi.innerRadius),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.55)),
      ),
      child: child,
    );
  }
}
