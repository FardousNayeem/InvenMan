import 'package:flutter/material.dart';

import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/theme/app_ui.dart';

/// Count, units, revenue and profit of the sales currently listed.
class SalesInsightBar extends StatelessWidget {
  final int saleCount;
  final int totalUnitsSold;
  final double revenue;
  final double profit;
  final bool isSearching;

  const SalesInsightBar({
    super.key,
    required this.saleCount,
    required this.totalUnitsSold,
    required this.revenue,
    required this.profit,
    required this.isSearching,
  });

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 760;

    final tiles = [
      AppInsightTile(
        label: 'Sales',
        value: '$saleCount',
        icon: Icons.receipt_long_outlined,
      ),
      AppInsightTile(
        label: 'Units',
        value: '$totalUnitsSold',
        icon: Icons.inventory_2_outlined,
      ),
      AppInsightTile(
        label: 'Revenue',
        value: MoneyUtils.text(revenue),
        icon: Icons.payments_outlined,
        isSensitive: true,
      ),
      AppInsightTile(
        label: 'Profit',
        value: MoneyUtils.text(profit),
        icon: Icons.trending_up_rounded,
        isSensitive: true,
      ),
    ];

    Widget row(List<Widget> children) {
      return Row(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(width: AppUi.tileGap),
            Expanded(child: children[i]),
          ],
        ],
      );
    }

    return Column(
      children: [
        if (isSearching) AppSearchNotice(resultCount: saleCount),
        if (compact) ...[
          row(tiles.sublist(0, 2)),
          const SizedBox(height: AppUi.tileGap),
          row(tiles.sublist(2)),
        ] else
          row(tiles),
      ],
    );
  }
}
