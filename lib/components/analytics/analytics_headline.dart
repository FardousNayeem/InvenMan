import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:invenman/app/providers/privacy_provider.dart';
import 'package:invenman/components/analytics/analytics_format.dart';
import 'package:invenman/services/analytics/analytics_engine.dart';
import 'package:invenman/theme/app_ui.dart';

/// Period sales total, change on the previous period and the key tiles.
class AnalyticsHeadline extends StatelessWidget {
  final AnalyticsReport report;

  const AnalyticsHeadline({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hide = context.watch<PrivacyProvider>().hideSensitiveValues;
    final change = report.revenueChange;
    final compact = MediaQuery.sizeOf(context).width < 640;
    const money = analyticsMoney;

    final changeText = change == null
        ? 'No earlier sales to compare'
        : '${change >= 0 ? 'Up' : 'Down'} ${change.abs().toStringAsFixed(change.abs() < 10 ? 1 : 0)}% on the previous period';

    final tiles = [
      AppInsightTile(
        label: 'Profit',
        value: money(report.current.profit),
        icon: Icons.trending_up_rounded,
        isSensitive: true,
      ),
      AppInsightTile(
        label: 'Units sold',
        value: '${report.current.units}',
        icon: Icons.inventory_2_outlined,
      ),
      AppInsightTile(
        label: 'Average sale',
        value: money(report.current.averageSale),
        icon: Icons.receipt_long_outlined,
        isSensitive: true,
      ),
      if (report.productKey == null)
        AppInsightTile(
          label: 'Cash received',
          value: money(report.cashCollected),
          icon: Icons.payments_outlined,
          isSensitive: true,
        )
      else
        AppInsightTile(
          label: 'Margin',
          value: '${report.current.marginPercent.toStringAsFixed(0)}%',
          icon: Icons.percent_rounded,
          isSensitive: true,
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sales',
          style: TextStyle(
            fontSize: 13,
            color: cs.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          hide ? analyticsHidden : money(report.current.revenue),
          style: AppUi.figure(
            TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              color: cs.onSurface,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${report.current.saleCount} ${report.current.saleCount == 1 ? 'sale' : 'sales'}. $changeText.',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: change != null && change < 0
                ? cs.error
                : cs.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        if (compact) ...[
          Row(
            children: [
              Expanded(child: tiles[0]),
              const SizedBox(width: AppUi.tileGap),
              Expanded(child: tiles[1]),
            ],
          ),
          const SizedBox(height: AppUi.tileGap),
          Row(
            children: [
              Expanded(child: tiles[2]),
              const SizedBox(width: AppUi.tileGap),
              Expanded(child: tiles[3]),
            ],
          ),
        ] else
          Row(
            children: [
              for (var i = 0; i < tiles.length; i++) ...[
                if (i > 0) const SizedBox(width: AppUi.tileGap),
                Expanded(child: tiles[i]),
              ],
            ],
          ),
        if (report.productKey == null &&
            report.outstandingInstallments > 0) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                'Still to collect on installments: ',
                style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
              ),
              Flexible(
                child: Text(
                  hide
                      ? analyticsHidden
                      : money(report.outstandingInstallments),
                  style: AppUi.figure(const TextStyle(fontSize: 13)),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
