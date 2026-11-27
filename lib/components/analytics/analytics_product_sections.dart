import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:invenman/app/providers/privacy_provider.dart';
import 'package:invenman/components/analytics/analytics_format.dart';
import 'package:invenman/services/analytics/analytics_engine.dart';
import 'package:invenman/theme/app_ui.dart';

class AnalyticsProductsSection extends StatelessWidget {
  final List<ProductPerformance> products;
  final ValueChanged<String> onOpen;

  const AnalyticsProductsSection({
    super.key,
    required this.products,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const money = analyticsMoney;
    final hide = context.watch<PrivacyProvider>().hideSensitiveValues;
    final shown = products.take(8).toList();

    return AppSectionCard(
      title: 'Best sellers',
      subtitle: 'Tap a product to see its own trend and stock outlook.',
      child: Column(
        children: [
          for (var i = 0; i < shown.length; i++)
            InkWell(
              borderRadius: BorderRadius.circular(AppUi.controlRadius),
              onTap: () => onOpen(shown[i].key),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      child: Text(
                        '${i + 1}',
                        style: AppUi.figure(
                          TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            shown[i].name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${shown[i].units} sold, ${(shown[i].share * 100).toStringAsFixed(0)}% of sales',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      hide ? analyticsHidden : money(shown[i].revenue),
                      style: AppUi.figure(const TextStyle(fontSize: 14)),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: cs.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class AnalyticsStockSection extends StatelessWidget {
  final List<StockInsight> stock;
  final bool single;
  final ValueChanged<int>? onOpen;

  const AnalyticsStockSection({
    super.key,
    required this.stock,
    required this.single,
    this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final rows = single
        ? stock
        : stock.where((s) => s.runningLow || s.isSlowMover).take(8).toList();
    if (rows.isEmpty) {
      return AppSectionCard(
        title: 'Stock outlook',
        child: Text(
          'No product is about to run out, and everything in stock has sold recently.',
          style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13.5),
        ),
      );
    }

    String outlook(StockInsight s) {
      if (s.quantity <= 0) return 'Out of stock';
      if (s.daysLeft == null) {
        return s.daysSinceLastSale == null
            ? 'No sales yet'
            : 'Last sold ${s.daysSinceLastSale} days ago';
      }
      final days = s.daysLeft!.ceil();
      return 'About $days ${days == 1 ? 'day' : 'days'} left at ${s.unitsPerDay.toStringAsFixed(s.unitsPerDay < 1 ? 2 : 1)} a day';
    }

    return AppSectionCard(
      title: 'Stock outlook',
      subtitle: 'Based on how fast each product sold over the last 90 days.',
      child: Column(
        children: [
          for (final s in rows)
            InkWell(
              borderRadius: BorderRadius.circular(AppUi.controlRadius),
              onTap: onOpen == null ? null : () => onOpen!(s.itemId),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
                child: Row(
                  children: [
                    Icon(
                      s.runningLow || s.quantity <= 0
                          ? Icons.warning_amber_rounded
                          : Icons.hourglass_bottom_rounded,
                      size: 20,
                      color: s.runningLow || s.quantity <= 0
                          ? cs.error
                          : cs.onSurfaceVariant,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${s.quantity} in stock. ${outlook(s)}.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (s.suggestedReorder > 0) ...[
                      const SizedBox(width: 8),
                      Text(
                        'Reorder ${s.suggestedReorder}',
                        style: AppUi.figure(const TextStyle(fontSize: 13)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class AnalyticsUnusualDaysSection extends StatelessWidget {
  final List<UnusualDay> days;

  const AnalyticsUnusualDaysSection({super.key, required this.days});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hide = context.watch<PrivacyProvider>().hideSensitiveValues;
    final format = DateFormat('EEE d MMM');
    const money = analyticsMoney;

    return AppSectionCard(
      title: 'Unusually busy days',
      child: Column(
        children: [
          for (final d in days)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      format.format(d.day),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    hide
                        ? analyticsHidden
                        : '${money(d.revenue)} (usual ${money(d.typical)})',
                    style: AppUi.figure(
                      TextStyle(
                        fontSize: 13,
                        color: cs.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
