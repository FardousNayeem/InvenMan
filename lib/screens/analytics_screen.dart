import 'package:flutter/material.dart';

import 'package:invenman/app/core/error_text.dart';
import 'package:invenman/components/analytics/analytics_chart_section.dart';
import 'package:invenman/components/analytics/analytics_forecast_section.dart';
import 'package:invenman/components/analytics/analytics_headline.dart';
import 'package:invenman/components/analytics/analytics_product_sections.dart';
import 'package:invenman/components/common/async_view.dart';
import 'package:invenman/controllers/analytics_controller.dart';
import 'package:invenman/services/analytics/analytics_engine.dart';
import 'package:invenman/theme/app_ui.dart';

class AnalyticsScreen extends StatefulWidget {
  /// When set, every figure is scoped to this one product.
  final String? productKey;

  /// True inside the home tab bar: the home app bar is already showing, so
  /// only the content is built.
  final bool embedded;

  const AnalyticsScreen({super.key, this.productKey, this.embedded = false});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  late final _controller = AnalyticsController(productKey: widget.productKey);

  @override
  void initState() {
    super.initState();
    _controller.load(reloadData: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openProduct(String key) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => AnalyticsScreen(productKey: key)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final c = _controller;
        final report = c.report;
        final title = widget.productKey == null
            ? 'Analytics'
            : (report?.productName ?? 'Product');

        final content = SafeArea(
          child: RefreshIndicator(
            onRefresh: () => c.load(reloadData: true),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppUi.pageHPadding,
                8,
                AppUi.pageHPadding,
                AppUi.pageBottomPadding + 8,
              ),
              children: [
                SegmentedButton<AnalyticsPeriod>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: AnalyticsPeriod.week,
                      label: Text('Week'),
                    ),
                    ButtonSegment(
                      value: AnalyticsPeriod.month,
                      label: Text('Month'),
                    ),
                    ButtonSegment(
                      value: AnalyticsPeriod.year,
                      label: Text('Year'),
                    ),
                  ],
                  selected: {c.period},
                  onSelectionChanged: (s) => c.setPeriod(s.first),
                ),
                const SizedBox(height: 6),
                Text(
                  c.period.label,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (c.loading && report == null)
                  const Padding(
                    padding: EdgeInsets.only(top: 80),
                    child: AppLoadingView(),
                  )
                else if (c.error != null && report == null)
                  Padding(
                    padding: const EdgeInsets.only(top: 40),
                    child: AppEmptyState(
                      icon: Icons.error_outline_rounded,
                      title: 'Analytics could not be loaded',
                      message: errorText(c.error!),
                      action: FilledButton.tonal(
                        onPressed: () => c.load(reloadData: true),
                        child: const Text('Try again'),
                      ),
                    ),
                  )
                else if (report != null)
                  ..._reportSections(c, report),
              ],
            ),
          ),
        );
        if (widget.embedded) return content;
        return Scaffold(
          appBar: AppBar(title: Text(title)),
          body: content,
        );
      },
    );
  }

  List<Widget> _reportSections(AnalyticsController c, AnalyticsReport report) {
    return [
      if (c.loading)
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: LinearProgressIndicator(minHeight: 2),
        ),
      if (c.error != null) ...[
        const SizedBox(height: 8),
        AppErrorBanner(
          error: c.error!,
          onRetry: () => c.load(reloadData: true),
        ),
      ],
      const SizedBox(height: 14),
      AnalyticsHeadline(report: report),
      const SizedBox(height: AppUi.sectionGap),
      AnalyticsChartSection(
        report: report,
        metric: c.metric,
        showTable: c.showTable,
        onMetricChanged: c.setMetric,
        onToggleTable: c.toggleTable,
      ),
      const SizedBox(height: AppUi.sectionGap),
      AnalyticsForecastSection(report: report),
      if (report.insights.isNotEmpty) ...[
        const SizedBox(height: AppUi.sectionGap),
        AnalyticsInsightsSection(insights: report.insights),
      ],
      if (report.products.isNotEmpty) ...[
        const SizedBox(height: AppUi.sectionGap),
        AnalyticsProductsSection(
          products: report.products,
          onOpen: _openProduct,
        ),
      ],
      if (report.stock.isNotEmpty) ...[
        const SizedBox(height: AppUi.sectionGap),
        AnalyticsStockSection(
          stock: report.stock,
          single: widget.productKey != null,
          onOpen: widget.productKey == null
              ? (id) => _openProduct('item:$id')
              : null,
        ),
      ],
      if (report.unusualDays.isNotEmpty) ...[
        const SizedBox(height: AppUi.sectionGap),
        AnalyticsUnusualDaysSection(days: report.unusualDays),
      ],
      const SizedBox(height: 18),
      Text(
        'Figures are worked out on this device from your own records. '
        'Forecasts use the trend in past sales and get better with more history.',
        style: TextStyle(
          fontSize: 12,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          height: 1.35,
        ),
      ),
    ];
  }
}

/// The Analytics tab in the home bottom bar.
class AnalyticsPage extends StatelessWidget {
  const AnalyticsPage({super.key});

  @override
  Widget build(BuildContext context) => const AnalyticsScreen(embedded: true);
}
