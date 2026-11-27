import 'package:flutter/foundation.dart';

import 'package:invenman/app/providers/data_changes.dart';
import 'package:invenman/services/analytics/analytics_engine.dart';
import 'package:invenman/services/analytics/analytics_service.dart';

enum ChartMetric { revenue, profit, units }

/// Period and metric choice, the cached records and the report built from
/// them. Changing the period reuses the cached records; a data change while
/// the screen is open reloads them.
class AnalyticsController extends ChangeNotifier {
  /// When set, every figure is scoped to this one product.
  final String? productKey;
  final DataChanges _changes;

  AnalyticsController({this.productKey, DataChanges? changes})
    : _changes = changes ?? DataChanges.instance {
    _changes.addListener(_onDataChanged);
  }

  AnalyticsPeriod _period = AnalyticsPeriod.month;
  ChartMetric _metric = ChartMetric.revenue;
  AnalyticsInput? _input;
  AnalyticsReport? _report;
  Object? _error;
  bool _loading = true;
  bool _showTable = false;
  int _requestId = 0;
  bool _disposed = false;

  AnalyticsPeriod get period => _period;
  ChartMetric get metric => _metric;
  AnalyticsReport? get report => _report;
  Object? get error => _error;
  bool get loading => _loading;
  bool get showTable => _showTable;

  void _onDataChanged() => load(reloadData: true);

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// The latest request wins; older results are dropped.
  Future<void> load({bool reloadData = false}) async {
    final request = ++_requestId;
    _loading = true;
    _error = null;
    _notify();
    try {
      var input = _input;
      if (reloadData || input == null) {
        input = await AnalyticsService.loadInput();
        if (_disposed) return;
        // Kept even when superseded: fresher records help the newer request.
        _input = input;
        if (request != _requestId) return;
      }
      final report = await AnalyticsService.report(
        period: _period,
        productKey: productKey,
        input: input,
      );
      if (_disposed || request != _requestId) return;
      _report = report;
    } catch (e) {
      if (_disposed || request != _requestId) return;
      _error = e;
    }
    _loading = false;
    _notify();
  }

  void setPeriod(AnalyticsPeriod period) {
    _period = period;
    load();
  }

  void setMetric(ChartMetric metric) {
    _metric = metric;
    _notify();
  }

  void toggleTable() {
    _showTable = !_showTable;
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    _changes.removeListener(_onDataChanged);
    super.dispose();
  }
}
