import 'package:flutter/material.dart';

import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/components/common/metric_chip.dart';
import 'package:invenman/components/common/responsive_card_utils.dart';
import 'package:invenman/models/item.dart';

class InventoryCardMetrics extends StatelessWidget {
  final Item item;
  final Color stockColor;
  final String stockLabel;

  const InventoryCardMetrics({
    super.key,
    required this.item,
    required this.stockColor,
    required this.stockLabel,
  });

  @override
  Widget build(BuildContext context) {
    final warrantyCount = item.warranties.length;

    return ResponsiveChipWrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        MetricChip(
          icon: Icons.shopping_bag_outlined,
          label: 'Cost',
          sensitiveText: MoneyUtils.text(item.costPrice),
          isSensitive: true,
        ),
        MetricChip(
          icon: Icons.sell_outlined,
          label: 'MRP',
          sensitiveText: MoneyUtils.text(item.sellingPrice),
          isSensitive: true,
        ),
        MetricChip(
          icon: Icons.inventory_2_outlined,
          label: 'Stock',
          valueText: stockLabel,
          valueColor: stockColor,
        ),
        if (warrantyCount > 0)
          MetricChip(
            icon: Icons.verified_outlined,
            label: 'Warranty',
            valueText: warrantyCount == 1 ? '1 type' : '$warrantyCount types',
          ),
        if (item.imagePaths.isNotEmpty)
          MetricChip(
            icon: Icons.image_outlined,
            label: 'Images',
            valueText: '${item.imagePaths.length}',
          ),
      ],
    );
  }
}
