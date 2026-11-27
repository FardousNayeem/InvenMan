import 'package:flutter/material.dart';

import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/components/common/info_row.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/theme/app_ui.dart';

/// Prices, margin, stock and the item's descriptive fields. Cost, MRP,
/// margin, markup and supplier are masked in privacy mode.
class ItemOverviewCard extends StatelessWidget {
  final Item item;
  final Color stockColor;
  final double marginAmount;
  final String markupText;
  final bool isLoss;
  final String createdAt;
  final String updatedAt;

  const ItemOverviewCard({
    super.key,
    required this.item,
    required this.stockColor,
    required this.marginAmount,
    required this.markupText,
    required this.isLoss,
    required this.createdAt,
    required this.updatedAt,
  });

  static Widget _pair(Widget a, Widget b) => Row(
    children: [
      Expanded(child: a),
      const SizedBox(width: AppUi.tileGap),
      Expanded(child: b),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final brand = item.brand.trim();
    final supplier = item.supplier.trim();
    const notProvided = 'Not provided';
    const rowGap = SizedBox(height: 8);

    return AppSectionCard(
      title: 'Overview',
      child: Column(
        children: [
          _pair(
            AppMetricTile(
              label: 'Cost',
              sensitiveText: MoneyUtils.text(item.costPrice),
              isSensitive: true,
              icon: Icons.shopping_bag_outlined,
            ),
            AppMetricTile(
              label: 'MRP',
              sensitiveText: MoneyUtils.text(item.sellingPrice),
              isSensitive: true,
              icon: Icons.sell_outlined,
            ),
          ),
          const SizedBox(height: AppUi.tileGap),
          _pair(
            AppMetricTile(
              label: 'Margin',
              sensitiveText: MoneyUtils.text(marginAmount),
              isSensitive: true,
              icon: Icons.trending_up_rounded,
              valueColor: isLoss ? Theme.of(context).colorScheme.error : null,
            ),
            AppMetricTile(
              label: 'Markup',
              sensitiveText: markupText,
              isSensitive: true,
              icon: Icons.percent_rounded,
            ),
          ),
          const SizedBox(height: AppUi.tileGap),
          _pair(
            AppMetricTile(
              label: 'Stock',
              valueText: '${item.quantity}',
              icon: Icons.inventory_2_outlined,
              valueColor: stockColor,
            ),
            AppMetricTile(
              label: 'Images',
              valueText: '${item.imagePaths.length}',
              icon: Icons.image_outlined,
            ),
          ),
          const SizedBox(height: 16),
          InfoRow(
            label: 'Brand',
            value: brand.isEmpty ? notProvided : brand,
            maxLines: 3,
          ),
          rowGap,
          InfoRow(
            label: 'Colors',
            value: item.colors.isEmpty ? notProvided : item.colors.join(', '),
            maxLines: 3,
          ),
          rowGap,
          InfoRow(
            label: 'Supplier',
            value: supplier.isEmpty ? notProvided : supplier,
            sensitive: true,
            maxLines: 3,
          ),
          rowGap,
          InfoRow(label: 'Created', value: createdAt, figure: true),
          rowGap,
          InfoRow(label: 'Updated', value: updatedAt, figure: true),
        ],
      ),
    );
  }
}

class ItemDescriptionCard extends StatelessWidget {
  final String description;
  final double minHeight;

  const ItemDescriptionCard({
    super.key,
    required this.description,
    this.minHeight = 220,
  });

  @override
  Widget build(BuildContext context) {
    final text = description.trim();

    return AppSectionCard(
      title: 'Description',
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: Align(
          alignment: Alignment.topLeft,
          child: Text(
            text.isEmpty ? 'No description.' : description,
            style: TextStyle(
              fontSize: 14.25,
              height: 1.6,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
