import 'package:invenman/models/installment_payment.dart';
import 'package:invenman/models/installment_plan.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/models/sale_record.dart';

enum AnalyticsPeriod { week, month, year }

extension AnalyticsPeriodText on AnalyticsPeriod {
  String get label => switch (this) {
    AnalyticsPeriod.week => 'Last 7 days',
    AnalyticsPeriod.month => 'Last 30 days',
    AnalyticsPeriod.year => 'Last 12 months',
  };

  String get nextLabel => switch (this) {
    AnalyticsPeriod.week => 'next 7 days',
    AnalyticsPeriod.month => 'next 30 days',
    AnalyticsPeriod.year => 'next month',
  };
}

class SeriesPoint {
  final DateTime start;
  final double revenue;
  final double profit;
  final int units;

  const SeriesPoint({
    required this.start,
    required this.revenue,
    required this.profit,
    required this.units,
  });
}

class PeriodTotals {
  final double revenue;
  final double profit;
  final int units;
  final int saleCount;

  const PeriodTotals({
    this.revenue = 0,
    this.profit = 0,
    this.units = 0,
    this.saleCount = 0,
  });

  double get averageSale => saleCount == 0 ? 0 : revenue / saleCount;
  double get marginPercent => revenue <= 0 ? 0 : profit / revenue * 100;
}

class ProductPerformance {
  final String key;
  final int? itemId;
  final String name;
  final String category;
  final double revenue;
  final double profit;
  final int units;
  final double share;

  /// A: top items making 80% of revenue, B: next 15%, C: the rest.
  final String abcClass;

  const ProductPerformance({
    required this.key,
    required this.itemId,
    required this.name,
    required this.category,
    required this.revenue,
    required this.profit,
    required this.units,
    required this.share,
    required this.abcClass,
  });
}

class StockInsight {
  final int itemId;
  final String name;
  final int quantity;
  final double unitsPerDay;
  final double? daysLeft;
  final int suggestedReorder;
  final int? daysSinceLastSale;
  final double valueAtCost;

  const StockInsight({
    required this.itemId,
    required this.name,
    required this.quantity,
    required this.unitsPerDay,
    required this.daysLeft,
    required this.suggestedReorder,
    required this.daysSinceLastSale,
    required this.valueAtCost,
  });

  bool get runningLow => daysLeft != null && daysLeft! <= 14;
  bool get isSlowMover =>
      quantity > 0 && (daysSinceLastSale == null || daysSinceLastSale! >= 60);
}

class RevenueForecast {
  final double expected;
  final double low;
  final double high;
  final String horizonLabel;

  const RevenueForecast({
    required this.expected,
    required this.low,
    required this.high,
    required this.horizonLabel,
  });
}

class UnusualDay {
  final DateTime day;
  final double revenue;
  final double typical;

  const UnusualDay({
    required this.day,
    required this.revenue,
    required this.typical,
  });
}

enum InsightTone { good, neutral, warning }

class Insight {
  final InsightTone tone;
  final String title;
  final String detail;

  const Insight(this.tone, this.title, this.detail);
}

class AnalyticsReport {
  final AnalyticsPeriod period;
  final DateTime from;
  final DateTime to;
  final String? productKey;
  final String? productName;
  final PeriodTotals current;
  final PeriodTotals previous;
  final List<SeriesPoint> series;
  final double cashCollected;
  final double outstandingInstallments;
  final List<ProductPerformance> products;
  final List<StockInsight> stock;
  final RevenueForecast? forecast;
  final String? forecastUnavailableReason;
  final double trendPerStep;
  final List<UnusualDay> unusualDays;
  final List<Insight> insights;

  const AnalyticsReport({
    required this.period,
    required this.from,
    required this.to,
    this.productKey,
    this.productName,
    required this.current,
    required this.previous,
    required this.series,
    required this.cashCollected,
    required this.outstandingInstallments,
    required this.products,
    required this.stock,
    required this.forecast,
    required this.forecastUnavailableReason,
    required this.trendPerStep,
    required this.unusualDays,
    required this.insights,
  });

  /// Percent change against the previous window, or null when there is no
  /// previous revenue to compare with.
  double? get revenueChange => _change(current.revenue, previous.revenue);
  double? get profitChange => _change(current.profit, previous.profit);

  static double? _change(double now, double before) {
    if (before <= 0) return null;
    return (now - before) / before * 100;
  }
}

class AnalyticsInput {
  final List<SaleRecord> sales;
  final List<Item> items;
  final List<InstallmentPlan> plans;
  final List<InstallmentPayment> payments;

  const AnalyticsInput({
    required this.sales,
    required this.items,
    required this.plans,
    required this.payments,
  });
}
