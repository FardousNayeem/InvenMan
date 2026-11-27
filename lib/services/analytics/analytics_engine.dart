import 'dart:math' as math;

import 'package:invenman/app/core/domain_constants.dart';
import 'package:invenman/models/sale_record.dart';
import 'package:invenman/services/analytics/analytics_models.dart';
import 'package:invenman/services/analytics/forecasting.dart';

export 'package:invenman/services/analytics/analytics_models.dart';

/// Pure computation: given every record and "now", builds the report. Dates
/// are bucketed by the local calendar day the sale happened.
class AnalyticsEngine {
  const AnalyticsEngine._();

  static String productKeyOf(SaleRecord s) => s.itemId != null
      ? 'item:${s.itemId}'
      : 'name:${s.itemName.trim().toLowerCase()}';

  // Local calendar day per instant, memoized for one build: toLocal plus a
  // DateTime constructor per sale per pass dominated report time.
  static final Map<int, DateTime> _dayCache = {};

  static DateTime _day(DateTime d) {
    return _dayCache.putIfAbsent(d.microsecondsSinceEpoch, () {
      final l = d.toLocal();
      return DateTime(l.year, l.month, l.day);
    });
  }

  static DateTime _monthStart(DateTime d) => DateTime(d.year, d.month);

  static AnalyticsReport build({
    required AnalyticsInput input,
    required AnalyticsPeriod period,
    required DateTime now,
    String? productKey,
  }) {
    _dayCache.clear();
    try {
      return _build(
        input: input,
        period: period,
        now: now,
        productKey: productKey,
      );
    } finally {
      _dayCache.clear();
    }
  }

  static AnalyticsReport _build({
    required AnalyticsInput input,
    required AnalyticsPeriod period,
    required DateTime now,
    String? productKey,
  }) {
    final today = _day(now);

    final DateTime from;
    final DateTime prevFrom;
    final DateTime to = today.add(const Duration(days: 1));
    switch (period) {
      case AnalyticsPeriod.week:
        from = today.subtract(const Duration(days: 6));
        prevFrom = from.subtract(const Duration(days: 7));
      case AnalyticsPeriod.month:
        from = today.subtract(const Duration(days: 29));
        prevFrom = from.subtract(const Duration(days: 30));
      case AnalyticsPeriod.year:
        from = DateTime(today.year - 1, today.month + 1);
        prevFrom = DateTime(today.year - 2, today.month + 1);
    }

    final scoped = productKey == null
        ? input.sales
        : input.sales.where((s) => productKeyOf(s) == productKey).toList();

    bool inRange(SaleRecord s, DateTime a, DateTime b) {
      final d = _day(s.soldAt);
      return !d.isBefore(a) && d.isBefore(b);
    }

    final currentSales = scoped.where((s) => inRange(s, from, to)).toList();
    final previousSales = scoped
        .where((s) => inRange(s, prevFrom, from))
        .toList();

    final series = _series(period, from, to, currentSales);
    final current = _totals(currentSales);
    final previous = _totals(previousSales);

    final cash = productKey == null
        ? _cashCollected(input, from, to)
        : current.revenue;
    final outstanding = productKey == null
        ? input.plans
              .where((p) => p.status != InstallmentPlanStatuses.completed)
              .fold(0.0, (a, p) => a + p.remainingBalance)
        : 0.0;

    final products = productKey == null
        ? _products(currentSales)
        : const <ProductPerformance>[];
    final stock = _stock(input, scoped, today, productKey);

    final forecastResult = _forecast(period, scoped, today);
    final trend = Forecasting.relativeSlope(
      series.map((p) => p.revenue).toList(),
    );
    final unusual = productKey == null
        ? _unusualDays(input.sales, from, today)
        : const <UnusualDay>[];

    final productName = productKey == null
        ? null
        : (scoped.isNotEmpty
              ? scoped.first.itemName
              : input.items
                        .where((i) => 'item:${i.id}' == productKey)
                        .map((i) => i.name)
                        .firstOrNull ??
                    'Product');

    final report = AnalyticsReport(
      period: period,
      from: from,
      to: to,
      productKey: productKey,
      productName: productName,
      current: current,
      previous: previous,
      series: series,
      cashCollected: cash,
      outstandingInstallments: outstanding,
      products: products,
      stock: stock,
      forecast: forecastResult.$1,
      forecastUnavailableReason: forecastResult.$2,
      trendPerStep: trend,
      unusualDays: unusual,
      insights: const [],
    );

    return AnalyticsReport(
      period: report.period,
      from: report.from,
      to: report.to,
      productKey: report.productKey,
      productName: report.productName,
      current: report.current,
      previous: report.previous,
      series: report.series,
      cashCollected: report.cashCollected,
      outstandingInstallments: report.outstandingInstallments,
      products: report.products,
      stock: report.stock,
      forecast: report.forecast,
      forecastUnavailableReason: report.forecastUnavailableReason,
      trendPerStep: report.trendPerStep,
      unusualDays: report.unusualDays,
      insights: _insights(report),
    );
  }

  static PeriodTotals _totals(List<SaleRecord> sales) {
    var revenue = 0.0, profit = 0.0;
    var units = 0;
    for (final s in sales) {
      revenue += s.sellPrice * s.quantitySold;
      profit += s.profit;
      units += s.quantitySold;
    }
    return PeriodTotals(
      revenue: revenue,
      profit: profit,
      units: units,
      saleCount: sales.length,
    );
  }

  static List<SeriesPoint> _series(
    AnalyticsPeriod period,
    DateTime from,
    DateTime to,
    List<SaleRecord> sales,
  ) {
    final monthly = period == AnalyticsPeriod.year;
    final starts = <DateTime>[];
    if (monthly) {
      for (var m = from; m.isBefore(to); m = DateTime(m.year, m.month + 1)) {
        starts.add(m);
      }
    } else {
      for (
        var d = from;
        d.isBefore(to);
        d = DateTime(d.year, d.month, d.day + 1)
      ) {
        starts.add(d);
      }
    }

    final revenue = List<double>.filled(starts.length, 0);
    final profit = List<double>.filled(starts.length, 0);
    final units = List<int>.filled(starts.length, 0);
    final index = {for (var i = 0; i < starts.length; i++) starts[i]: i};

    for (final s in sales) {
      final day = _day(s.soldAt);
      final key = monthly ? _monthStart(day) : day;
      final i = index[key];
      if (i == null) continue;
      revenue[i] += s.sellPrice * s.quantitySold;
      profit[i] += s.profit;
      units[i] += s.quantitySold;
    }

    return [
      for (var i = 0; i < starts.length; i++)
        SeriesPoint(
          start: starts[i],
          revenue: revenue[i],
          profit: profit[i],
          units: units[i],
        ),
    ];
  }

  /// Money that actually came in: direct sales in full, installment down
  /// payments at the sale, and installment rows by the date they were paid.
  static double _cashCollected(
    AnalyticsInput input,
    DateTime from,
    DateTime to,
  ) {
    bool inWindow(DateTime d) {
      final day = _day(d);
      return !day.isBefore(from) && day.isBefore(to);
    }

    var cash = 0.0;
    final planBySale = {for (final p in input.plans) p.saleRecordId: p};

    for (final s in input.sales) {
      if (!inWindow(s.soldAt)) continue;
      if (s.paymentType == PaymentTypes.installment) {
        cash += planBySale[s.id]?.downPayment ?? 0;
      } else {
        cash += s.sellPrice * s.quantitySold;
      }
    }

    for (final p in input.payments) {
      // Paid dates are stored as UTC midnight calendar dates.
      final paid = p.paidDate;
      if (paid == null || p.amountPaid <= 0) continue;
      final day = DateTime(
        paid.toUtc().year,
        paid.toUtc().month,
        paid.toUtc().day,
      );
      if (!day.isBefore(from) && day.isBefore(to)) cash += p.amountPaid;
    }
    return cash;
  }

  static List<ProductPerformance> _products(List<SaleRecord> sales) {
    final byKey = <String, List<SaleRecord>>{};
    for (final s in sales) {
      byKey.putIfAbsent(productKeyOf(s), () => []).add(s);
    }
    final total = sales.fold(0.0, (a, s) => a + s.sellPrice * s.quantitySold);

    final rows = byKey.entries.map((e) {
      final t = _totals(e.value);
      final first = e.value.first;
      return (e.key, first, t);
    }).toList()..sort((a, b) => b.$3.revenue.compareTo(a.$3.revenue));

    var cumulative = 0.0;
    return [
      for (final r in rows)
        () {
          final share = total <= 0 ? 0.0 : r.$3.revenue / total;
          final before = cumulative;
          cumulative += share;
          final abc = before < 0.8 ? 'A' : (before < 0.95 ? 'B' : 'C');
          return ProductPerformance(
            key: r.$1,
            itemId: r.$2.itemId,
            name: r.$2.itemName,
            category: r.$2.category,
            revenue: r.$3.revenue,
            profit: r.$3.profit,
            units: r.$3.units,
            share: share,
            abcClass: abc,
          );
        }(),
    ];
  }

  static List<StockInsight> _stock(
    AnalyticsInput input,
    List<SaleRecord> sales,
    DateTime today,
    String? productKey,
  ) {
    final items = productKey == null
        ? input.items
        : input.items.where((i) => 'item:${i.id}' == productKey).toList();

    // Group once: scanning every sale per item was O(items x sales) and took
    // about 2 s for 2,000 items and 20,000 sales.
    final cutoff30 = today.subtract(const Duration(days: 29));
    final cutoff90 = today.subtract(const Duration(days: 89));
    final units30 = <int, int>{};
    final units90 = <int, int>{};
    final lastSaleDay = <int, DateTime>{};
    for (final sale in sales) {
      final id = sale.itemId;
      if (id == null) continue;
      final day = _day(sale.soldAt);
      if (!day.isBefore(cutoff30)) {
        units30[id] = (units30[id] ?? 0) + sale.quantitySold;
      }
      if (!day.isBefore(cutoff90)) {
        units90[id] = (units90[id] ?? 0) + sale.quantitySold;
      }
      final last = lastSaleDay[id];
      if (last == null || day.isAfter(last)) lastSaleDay[id] = day;
    }

    final result = <StockInsight>[];
    for (final item in items) {
      if (item.id == null) continue;

      // Recent weeks count more than the quarter average.
      final velocity =
          0.6 * (units30[item.id] ?? 0) / 30 +
          0.4 * (units90[item.id] ?? 0) / 90;
      final lastSale = lastSaleDay[item.id];
      final daysSince = lastSale == null
          ? null
          : today.difference(lastSale).inDays;

      final daysLeft = velocity > 0 ? item.quantity / velocity : null;
      // Enough to cover the next 30 days of expected sales.
      final reorder = math.max(0, (velocity * 30 - item.quantity).ceil());

      result.add(
        StockInsight(
          itemId: item.id!,
          name: item.name,
          quantity: item.quantity,
          unitsPerDay: velocity,
          daysLeft: daysLeft,
          suggestedReorder: reorder,
          daysSinceLastSale: daysSince,
          valueAtCost: item.costPrice * item.quantity,
        ),
      );
    }

    result.sort((a, b) {
      final ad = a.daysLeft ?? double.infinity;
      final bd = b.daysLeft ?? double.infinity;
      return ad.compareTo(bd);
    });
    return result;
  }

  static (RevenueForecast?, String?) _forecast(
    AnalyticsPeriod period,
    List<SaleRecord> sales,
    DateTime today,
  ) {
    if (period == AnalyticsPeriod.year) {
      final firstMonth = DateTime(today.year - 2, today.month);
      final months = <DateTime>[
        for (
          var m = firstMonth;
          !m.isAfter(DateTime(today.year, today.month));
          m = DateTime(m.year, m.month + 1)
        )
          m,
      ];
      // The running month is incomplete, so it is left out of the fit.
      months.removeLast();
      final totals = {for (final m in months) m: 0.0};
      for (final s in sales) {
        final key = _monthStart(_day(s.soldAt));
        if (totals.containsKey(key)) {
          totals[key] = totals[key]! + s.sellPrice * s.quantitySold;
        }
      }
      final values = months.map((m) => totals[m]!).toList();
      final firstActive = values.indexWhere((v) => v > 0);
      if (firstActive < 0 || values.length - firstActive < 6) {
        return (null, 'Needs at least 6 months of sales.');
      }
      final f = Forecasting.holt(values.sublist(firstActive), 1);
      if (f == null) return (null, 'Needs at least 6 months of sales.');
      return (
        RevenueForecast(
          expected: f.total,
          low: f.lower80,
          high: f.upper80,
          horizonLabel: 'next month',
        ),
        null,
      );
    }

    final horizon = period == AnalyticsPeriod.week ? 7 : 30;
    final firstDay = today.subtract(const Duration(days: 119));
    final daily = List<double>.filled(120, 0);
    for (final s in sales) {
      final i = _day(s.soldAt).difference(firstDay).inDays;
      if (i >= 0 && i < 120) daily[i] += s.sellPrice * s.quantitySold;
    }
    final firstActive = daily.indexWhere((v) => v > 0);
    final activeDays = daily.where((v) => v > 0).length;
    if (firstActive < 0 || 120 - firstActive < 21 || activeDays < 5) {
      return (
        null,
        'Needs about 3 weeks of sales with at least 5 selling days.',
      );
    }

    // Weekly totals smooth out day-of-week noise better than daily values.
    final trimmed = daily.sublist(firstActive);
    final weeks = <double>[];
    for (var end = trimmed.length; end - 7 >= 0; end -= 7) {
      weeks.insert(0, trimmed.sublist(end - 7, end).fold(0.0, (a, b) => a + b));
    }
    final weeksAhead = horizon == 7 ? 1 : 4;
    final f = Forecasting.holt(weeks, weeksAhead);
    if (f == null) {
      return (null, 'Needs about 6 weeks of sales for a forecast.');
    }
    final scale = horizon == 7 ? 1.0 : 30 / 28;
    return (
      RevenueForecast(
        expected: f.total * scale,
        low: f.lower80 * scale,
        high: f.upper80 * scale,
        horizonLabel: horizon == 7 ? 'next 7 days' : 'next 30 days',
      ),
      null,
    );
  }

  static List<UnusualDay> _unusualDays(
    List<SaleRecord> sales,
    DateTime from,
    DateTime today,
  ) {
    final start = from.subtract(const Duration(days: 28));
    final length = today.difference(start).inDays + 1;
    final daily = List<double>.filled(length, 0);
    for (final s in sales) {
      final i = _day(s.soldAt).difference(start).inDays;
      if (i >= 0 && i < length) daily[i] += s.sellPrice * s.quantitySold;
    }

    final outliers = Forecasting.highOutliers(daily, minHistory: 14);
    final windowStart = from.difference(start).inDays;
    return [
      for (final i in outliers)
        if (i >= windowStart)
          UnusualDay(
            day: start.add(Duration(days: i)),
            revenue: daily[i],
            typical: Forecasting.median(daily.sublist(math.max(0, i - 28), i)),
          ),
    ];
  }

  static List<Insight> _insights(AnalyticsReport r) {
    final out = <Insight>[];
    final change = r.revenueChange;

    if (r.current.saleCount == 0) {
      out.add(
        const Insight(
          InsightTone.neutral,
          'No sales in this period',
          'Insights appear once sales are recorded.',
        ),
      );
    } else if (change != null && change.abs() >= 5) {
      out.add(
        Insight(
          change > 0 ? InsightTone.good : InsightTone.warning,
          change > 0
              ? 'Sales up ${change.toStringAsFixed(0)}%'
              : 'Sales down ${change.abs().toStringAsFixed(0)}%',
          'Compared with the ${r.period == AnalyticsPeriod.year ? 'previous 12 months' : 'previous ${r.period == AnalyticsPeriod.week ? '7' : '30'} days'}.',
        ),
      );
    }

    if (r.products.isNotEmpty) {
      final top = r.products.first;
      out.add(
        Insight(
          InsightTone.neutral,
          '${top.name} brought in ${(top.share * 100).toStringAsFixed(0)}% of sales',
          '${top.units} sold in this period.',
        ),
      );
      final aCount = r.products.where((p) => p.abcClass == 'A').length;
      if (r.products.length >= 5) {
        out.add(
          Insight(
            InsightTone.neutral,
            '$aCount of ${r.products.length} products make 80% of sales',
            'Keep these in stock first.',
          ),
        );
      }
    }

    final low = r.stock.where((s) => s.runningLow && s.quantity > 0).toList();
    if (low.isNotEmpty) {
      final first = low.first;
      out.add(
        Insight(
          InsightTone.warning,
          low.length == 1
              ? '${first.name} may run out in ${first.daysLeft!.ceil()} days'
              : '${low.length} products may run out within 2 weeks',
          'Based on how fast they sold over the last 90 days.',
        ),
      );
    }

    final slow = r.stock.where((s) => s.isSlowMover).toList();
    if (slow.isNotEmpty && r.productKey == null) {
      out.add(
        Insight(
          InsightTone.warning,
          '${slow.length} ${slow.length == 1 ? 'product has' : 'products have'} not sold in 60 days',
          'Money is tied up in this stock. Consider a discount or a bundle.',
        ),
      );
    }

    if (r.unusualDays.isNotEmpty) {
      out.add(
        Insight(
          InsightTone.neutral,
          '${r.unusualDays.length} unusually busy ${r.unusualDays.length == 1 ? 'day' : 'days'}',
          'Sales well above the usual day. Check what drove them.',
        ),
      );
    }

    return out;
  }
}
