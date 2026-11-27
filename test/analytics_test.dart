import 'package:flutter_test/flutter_test.dart';

import 'package:invenman/app/core/domain_constants.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/models/sale_record.dart';
import 'package:invenman/services/analytics/analytics_engine.dart';
import 'package:invenman/services/analytics/forecasting.dart';

final now = DateTime(2026, 11, 9, 15);

SaleRecord sale({
  required int daysAgo,
  int itemId = 1,
  String name = 'Galaxy A15',
  int qty = 1,
  double price = 1000,
  double cost = 800,
}) {
  final at = DateTime(now.year, now.month, now.day - daysAgo, 12).toUtc();
  return SaleRecord(
    itemId: itemId,
    itemName: name,
    category: 'PHONE',
    quantitySold: qty,
    costPrice: cost,
    sellPrice: price,
    profit: (price - cost) * qty,
    paymentType: PaymentTypes.direct,
    soldAt: at,
  );
}

Item item(int id, String name, int qty, {double cost = 800}) => Item(
  id: id,
  name: name,
  description: '',
  category: 'PHONE',
  costPrice: cost,
  sellingPrice: 1000,
  quantity: qty,
  supplier: '',
  createdAt: now.toUtc(),
  updatedAt: now.toUtc(),
);

AnalyticsReport build(
  List<SaleRecord> sales,
  AnalyticsPeriod period, {
  List<Item> items = const [],
  String? productKey,
}) => AnalyticsEngine.build(
  input: AnalyticsInput(sales: sales, items: items, plans: [], payments: []),
  period: period,
  now: now,
  productKey: productKey,
);

void main() {
  group('forecasting', () {
    test('holt follows a steady upward trend', () {
      final series = [for (var i = 0; i < 12; i++) 100.0 + i * 10];
      final f = Forecasting.holt(series, 1)!;
      expect(f.values.single, closeTo(220, 15));
      expect(f.lower80, lessThanOrEqualTo(f.total));
      expect(f.upper80, greaterThanOrEqualTo(f.total));
    });

    test('holt never forecasts negative sales', () {
      final series = [for (var i = 0; i < 10; i++) 100.0 - i * 15];
      final f = Forecasting.holt(series, 3)!;
      expect(f.values.every((v) => v >= 0), isTrue);
    });

    test('too little history gives no forecast', () {
      expect(Forecasting.holt([1, 2, 3], 1), isNull);
    });

    test('a spike is flagged, ordinary noise is not', () {
      final series = <double>[
        for (var i = 0; i < 30; i++) 100.0 + (i % 3) * 10,
        900,
        105,
      ];
      expect(Forecasting.highOutliers(series), [30]);
    });

    test('relative slope sign follows the trend', () {
      expect(Forecasting.relativeSlope([1, 2, 3, 4, 5]), greaterThan(0));
      expect(Forecasting.relativeSlope([5, 4, 3, 2, 1]), lessThan(0));
    });
  });

  group('report', () {
    test('week totals, previous window and change', () {
      final r = build([
        sale(daysAgo: 0, qty: 2),
        sale(daysAgo: 6),
        sale(daysAgo: 7), // previous window
        sale(daysAgo: 30), // outside both
      ], AnalyticsPeriod.week);

      expect(r.series, hasLength(7));
      expect(r.current.revenue, 3000);
      expect(r.current.units, 3);
      expect(r.previous.revenue, 1000);
      expect(r.revenueChange, closeTo(200, 0.001));
      expect(r.current.marginPercent, closeTo(20, 0.001));
    });

    test('year view has 12 monthly buckets ending this month', () {
      final r = build([
        sale(daysAgo: 0),
        sale(daysAgo: 40),
      ], AnalyticsPeriod.year);
      expect(r.series, hasLength(12));
      expect(r.series.last.start, DateTime(2026, 11));
      expect(r.series.last.revenue, 1000);
    });

    test('products are ranked with ABC classes', () {
      final r = build([
        sale(daysAgo: 1, itemId: 1, name: 'Phone', price: 8000),
        sale(daysAgo: 1, itemId: 2, name: 'Charger', price: 1500),
        sale(daysAgo: 1, itemId: 3, name: 'Cable', price: 500),
      ], AnalyticsPeriod.month);
      expect(r.products.map((p) => p.name), ['Phone', 'Charger', 'Cable']);
      expect(r.products.map((p) => p.abcClass), ['A', 'B', 'C']);
      expect(r.products.first.share, closeTo(0.8, 0.001));
    });

    test('stock runs out estimate and reorder suggestion', () {
      final sales = [for (var d = 0; d < 30; d++) sale(daysAgo: d)];
      final r = build(
        sales,
        AnalyticsPeriod.month,
        items: [item(1, 'Galaxy A15', 5)],
      );
      final s = r.stock.single;
      expect(s.unitsPerDay, greaterThan(0.5));
      expect(s.daysLeft, lessThan(10));
      expect(s.suggestedReorder, greaterThan(10));
      expect(r.insights.any((i) => i.title.contains('may run out')), isTrue);
    });

    test('unsold stock is a slow mover', () {
      final r = build(
        [],
        AnalyticsPeriod.month,
        items: [item(9, 'Old fridge', 3)],
      );
      expect(r.stock.single.isSlowMover, isTrue);
      expect(
        r.insights.any((i) => i.title.contains('not sold in 60 days')),
        isTrue,
      );
    });

    test('product view scopes everything to one product', () {
      final r = build(
        [
          sale(daysAgo: 1, itemId: 1, name: 'Phone'),
          sale(daysAgo: 1, itemId: 2, name: 'Charger', price: 300),
        ],
        AnalyticsPeriod.week,
        items: [item(1, 'Phone', 4)],
        productKey: 'item:1',
      );
      expect(r.productName, 'Phone');
      expect(r.current.revenue, 1000);
      expect(r.stock.single.itemId, 1);
    });

    test('forecast needs enough history, then appears', () {
      expect(build([sale(daysAgo: 1)], AnalyticsPeriod.week).forecast, isNull);

      final steady = [for (var d = 0; d < 70; d++) sale(daysAgo: d)];
      final r = build(steady, AnalyticsPeriod.week);
      expect(r.forecast, isNotNull);
      expect(r.forecast!.expected, closeTo(7000, 1500));
    });

    test('a single huge day is reported as unusual', () {
      final sales = [
        for (var d = 1; d < 60; d++) sale(daysAgo: d),
        sale(daysAgo: 0, qty: 20),
      ];
      final r = build(sales, AnalyticsPeriod.week);
      expect(r.unusualDays, hasLength(1));
      expect(r.unusualDays.single.revenue, 20000);
    });

    test('insight copy has no dashes', () {
      final r = build(
        [for (var d = 0; d < 30; d++) sale(daysAgo: d)],
        AnalyticsPeriod.month,
        items: [item(1, 'Galaxy A15', 2), item(2, 'Old fridge', 3)],
      );
      for (final i in r.insights) {
        expect(
          '${i.title} ${i.detail}',
          isNot(matches(RegExp('[\\u2013\\u2014]'))),
        );
      }
    });
  });
}
