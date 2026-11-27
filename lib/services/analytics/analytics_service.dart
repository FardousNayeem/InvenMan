import 'package:flutter/foundation.dart';

import 'package:invenman/services/analytics/analytics_engine.dart';
import 'package:invenman/services/repositories/installment_repository.dart';
import 'package:invenman/services/repositories/item_repository.dart';
import 'package:invenman/services/repositories/sale_repository.dart';

class AnalyticsService {
  const AnalyticsService._();

  static Future<AnalyticsInput> loadInput() async {
    final plans = await InstallmentRepository.fetchInstallmentPlans();
    final grouped = await InstallmentRepository.fetchPaymentsGroupedByPlan();
    return AnalyticsInput(
      sales: await SaleRepository.fetchSaleRecords(),
      items: await ItemRepository.fetchItems(),
      plans: plans,
      payments: [for (final list in grouped.values) ...list],
    );
  }

  /// Loads the records once and computes on a background isolate, so years
  /// of sales do not stall the UI.
  static Future<AnalyticsReport> report({
    required AnalyticsPeriod period,
    String? productKey,
    AnalyticsInput? input,
  }) async {
    final data = input ?? await loadInput();
    return compute(_build, (data, period, productKey, DateTime.now()));
  }

  static AnalyticsReport _build(
    (AnalyticsInput, AnalyticsPeriod, String?, DateTime) args,
  ) {
    return AnalyticsEngine.build(
      input: args.$1,
      period: args.$2,
      productKey: args.$3,
      now: args.$4,
    );
  }
}
