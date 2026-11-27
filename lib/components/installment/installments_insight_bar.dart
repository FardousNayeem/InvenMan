import 'package:flutter/material.dart';

import 'package:invenman/components/common/money_text.dart';
import 'package:invenman/controllers/installments_controller.dart';
import 'package:invenman/theme/app_ui.dart';

class InstallmentsInsightBar extends StatelessWidget {
  final InstallmentsSummary summary;
  final bool isFiltering;
  final int resultCount;

  const InstallmentsInsightBar({
    super.key,
    required this.summary,
    required this.isFiltering,
    required this.resultCount,
  });

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 760;

    final tiles = [
      AppInsightTile(
        label: 'Plans',
        value: '${summary.totalPlans}',
        icon: Icons.receipt_long_outlined,
      ),
      AppInsightTile(
        label: 'Active',
        value: '${summary.activeCount}',
        icon: Icons.play_circle_outline_rounded,
      ),
      AppInsightTile(
        label: 'Overdue',
        value: '${summary.overdueCount}',
        icon: Icons.warning_amber_rounded,
      ),
      AppInsightTile(
        label: 'Due now',
        value: '${summary.dueNowCount}',
        icon: Icons.calendar_month_outlined,
      ),
    ];

    final outstandingTile = AppInsightTile(
      label: 'Outstanding',
      value: MoneyText.format(summary.outstanding),
      isSensitive: true,
      icon: Icons.account_balance_wallet_outlined,
    );

    Widget pair(Widget a, Widget b) => Row(
      children: [
        Expanded(child: a),
        const SizedBox(width: AppUi.tileGap),
        Expanded(child: b),
      ],
    );

    return Column(
      children: [
        if (isFiltering) AppSearchNotice(resultCount: resultCount),
        if (compact) ...[
          pair(tiles[0], tiles[1]),
          const SizedBox(height: AppUi.tileGap),
          pair(tiles[2], tiles[3]),
          const SizedBox(height: AppUi.tileGap),
          outstandingTile,
        ] else
          Row(
            children: [
              for (final tile in [...tiles, outstandingTile]) ...[
                if (tile != tiles.first) const SizedBox(width: AppUi.tileGap),
                Expanded(child: tile),
              ],
            ],
          ),
      ],
    );
  }
}
