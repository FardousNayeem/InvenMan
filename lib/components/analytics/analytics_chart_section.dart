import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:invenman/app/providers/privacy_provider.dart';
import 'package:invenman/components/analytics/analytics_format.dart';
import 'package:invenman/components/analytics/revenue_bar_chart.dart';
import 'package:invenman/controllers/analytics_controller.dart';
import 'package:invenman/services/analytics/analytics_engine.dart';
import 'package:invenman/theme/app_ui.dart';

/// Sales, profit or units over the period, as a bar chart or a table.
class AnalyticsChartSection extends StatelessWidget {
  final AnalyticsReport report;
  final ChartMetric metric;
  final bool showTable;
  final ValueChanged<ChartMetric> onMetricChanged;
  final VoidCallback onToggleTable;

  const AnalyticsChartSection({
    super.key,
    required this.report,
    required this.metric,
    required this.showTable,
    required this.onMetricChanged,
    required this.onToggleTable,
  });

  @override
  Widget build(BuildContext context) {
    final hide = context.watch<PrivacyProvider>().hideSensitiveValues;
    final monthly = report.period == AnalyticsPeriod.year;
    final labelFormat = monthly
        ? DateFormat('MMM yy')
        : DateFormat('EEE d MMM');

    final values = [
      for (final p in report.series)
        switch (metric) {
          ChartMetric.revenue => p.revenue,
          ChartMetric.profit => p.profit,
          ChartMetric.units => p.units.toDouble(),
        },
    ];
    final isMoney = metric != ChartMetric.units;
    String format(double v) {
      if (!isMoney) return '${v.round()} sold';
      return hide ? analyticsHidden : analyticsMoney(v);
    }

    final metricName = switch (metric) {
      ChartMetric.revenue => 'Sales',
      ChartMetric.profit => 'Profit',
      ChartMetric.units => 'Units sold',
    };

    return AppSectionCard(
      title: '$metricName by ${monthly ? 'month' : 'day'}',
      trailing: TextButton(
        onPressed: onToggleTable,
        child: Text(showTable ? 'Chart' : 'Table'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final m in ChartMetric.values)
                ChoiceChip(
                  label: Text(switch (m) {
                    ChartMetric.revenue => 'Sales',
                    ChartMetric.profit => 'Profit',
                    ChartMetric.units => 'Units',
                  }),
                  selected: metric == m,
                  onSelected: (_) => onMetricChanged(m),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (showTable)
            _SeriesTable(
              rows: [
                for (var i = 0; i < report.series.length; i++)
                  (
                    labelFormat.format(report.series[i].start),
                    format(values[i]),
                  ),
              ],
            )
          else
            RevenueBarChart(
              values: values,
              labels: [
                for (final p in report.series) labelFormat.format(p.start),
              ],
              formatValue: format,
              hideScale: hide && isMoney,
              semanticsLabel: '$metricName chart, ${report.period.label}',
            ),
        ],
      ),
    );
  }
}

class _SeriesTable extends StatelessWidget {
  final List<(String, String)> rows;

  const _SeriesTable({required this.rows});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        for (final r in rows.reversed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    r.$1,
                    style: TextStyle(color: cs.onSurfaceVariant),
                  ),
                ),
                Text(
                  r.$2,
                  style: AppUi.figure(const TextStyle(fontSize: 13.5)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
