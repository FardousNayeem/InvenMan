import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:invenman/app/providers/stock_settings_provider.dart';
import 'package:invenman/components/common/interactive_card_shell.dart';
import 'package:invenman/components/common/responsive_card_utils.dart';
import 'package:invenman/components/inventory/card/card_actions.dart';
import 'package:invenman/components/inventory/card/card_info.dart';
import 'package:invenman/components/inventory/card/card_metrics.dart';
import 'package:invenman/components/inventory/card/item_visual.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/theme/app_ui.dart';

class InventoryCard extends StatelessWidget {
  final Item item;
  final String formattedCreatedAt;
  final String formattedUpdatedAt;
  final VoidCallback onSell;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onRestock;
  final VoidCallback? onTap;

  const InventoryCard({
    super.key,
    required this.item,
    required this.formattedCreatedAt,
    required this.formattedUpdatedAt,
    required this.onSell,
    required this.onEdit,
    required this.onDelete,
    this.onRestock,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final compact = ResponsiveCardUtils.isCompact(context);
    final cs = Theme.of(context).colorScheme;
    final stock = context.watch<StockSettingsProvider>();

    final Color stockColor;
    final String stockLabel;
    if (stock.isOutOfStock(item.quantity)) {
      stockColor = cs.error;
      stockLabel = '${item.quantity} (out)';
    } else if (stock.isLowStock(item.quantity)) {
      stockColor = Colors.orange.shade800;
      stockLabel = '${item.quantity} (low)';
    } else {
      stockColor = cs.onSurface;
      stockLabel = '${item.quantity}';
    }

    final visualSize = ResponsiveCardUtils.visualSize(context);
    final metrics = InventoryCardMetrics(
      item: item,
      stockColor: stockColor,
      stockLabel: stockLabel,
    );
    InventoryCardActions actions({required bool compact}) =>
        InventoryCardActions(
          inStock: item.quantity > 0,
          onSell: onSell,
          onEdit: onEdit,
          onDelete: onDelete,
          onRestock: onRestock,
          compact: compact,
        );

    return InteractiveCardShell(
      onTap: onTap,
      borderRadius: AppUi.cardRadius,
      pressedScale: 0.988,
      child: Padding(
        padding: ResponsiveCardUtils.cardPadding(context),
        child: compact
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      InventoryItemVisual(item: item, size: visualSize),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InventoryCardTitle(item: item, compact: true),
                            const SizedBox(height: 6),
                            InventoryCardMeta(item: item, compact: true),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: InventoryCardDates(
                          createdAt: formattedCreatedAt,
                          updatedAt: formattedUpdatedAt,
                        ),
                      ),
                      const SizedBox(width: 10),
                      actions(compact: true),
                    ],
                  ),
                  const SizedBox(height: 12),
                  metrics,
                ],
              )
            : Row(
                children: [
                  InventoryItemVisual(item: item, size: visualSize),
                  SizedBox(width: ResponsiveCardUtils.horizontalGap(context)),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        InventoryCardTitle(item: item, compact: false),
                        const SizedBox(height: 8),
                        InventoryCardMeta(item: item),
                        const SizedBox(height: 14),
                        metrics,
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 430),
                    child: SizedBox(
                      height: visualSize + 72,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          InventoryCardDates(
                            createdAt: formattedCreatedAt,
                            updatedAt: formattedUpdatedAt,
                            singleLineEnd: true,
                          ),
                          const Spacer(),
                          actions(compact: false),
                          const Spacer(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
