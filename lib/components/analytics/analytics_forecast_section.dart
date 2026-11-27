import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:invenman/app/providers/privacy_provider.dart';
import 'package:invenman/components/analytics/analytics_format.dart';
import 'package:invenman/services/analytics/analytics_engine.dart';
import 'package:invenman/theme/app_ui.dart';

class AnalyticsForecastSection extends StatelessWidget {
  final AnalyticsReport report;

  const AnalyticsForecastSection({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const money = analyticsMoney;
    final hide = context.watch<PrivacyProvider>().hideSensitiveValues;
    final f = report.forecast;

    return AppSectionCard(
      title: 'Forecast',
      child: f == null
          ? Text(
              'Not enough history yet. ${report.forecastUnavailableReason ?? ''}',
              style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13.5),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Expected sales, ${f.horizonLabel}',
                  style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(
                  hide ? analyticsHidden : money(f.expected),
                  style: AppUi.figure(
                    const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hide
                      ? 'Likely range hidden.'
                      : 'Likely between ${money(f.low)} and ${money(f.high)}. A wide range means less certainty.',
                  style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
                ),
                if (report.trendPerStep.abs() >= 0.02) ...[
                  const SizedBox(height: 8),
                  Text(
                    report.trendPerStep > 0
                        ? 'Sales have been trending up over this period.'
                        : 'Sales have been trending down over this period.',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

class AnalyticsInsightsSection extends StatelessWidget {
  final List<Insight> insights;

  const AnalyticsInsightsSection({super.key, required this.insights});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return AppSectionCard(
      title: 'What stands out',
      child: Column(
        children: [
          for (var i = 0; i < insights.length; i++) ...[
            if (i > 0) const Divider(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  switch (insights[i].tone) {
                    InsightTone.good => Icons.north_east_rounded,
                    InsightTone.warning => Icons.warning_amber_rounded,
                    InsightTone.neutral => Icons.info_outline_rounded,
                  },
                  size: 20,
                  color: insights[i].tone == InsightTone.warning
                      ? cs.error
                      : cs.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        insights[i].title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        insights[i].detail,
                        style: TextStyle(
                          fontSize: 13,
                          color: cs.onSurfaceVariant,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
