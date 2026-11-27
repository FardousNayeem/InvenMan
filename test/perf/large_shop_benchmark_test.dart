@Tags(['perf'])
library;

import 'package:flutter_test/flutter_test.dart';

import 'package:invenman/services/analytics/analytics_engine.dart';
import 'package:invenman/services/analytics/analytics_service.dart';
import 'package:invenman/services/database/app_database.dart';
import 'package:invenman/services/export/csv_export_service.dart';
import 'package:invenman/services/installment/installment_ledger.dart';
import 'package:invenman/services/repositories/history_repository.dart';
import 'package:invenman/services/repositories/installment_repository.dart';
import 'package:invenman/services/repositories/item_repository.dart';
import 'package:invenman/services/repositories/sale_repository.dart';

/// Not part of the normal suite: `flutter test --tags perf test/perf`.
/// Seeds a large shop and prints how long each read takes.
Future<void> seed() async {
  final db = await AppDatabase.db;
  final now = DateTime.now().toUtc();
  String iso(DateTime d) => d.toIso8601String();
  final batch = db.batch();
  for (var i = 1; i <= 2000; i++) {
    batch.rawInsert(
      "INSERT INTO items(name,description,category,brand,colors_json,cost_price,selling_price,quantity,supplier,warranties_json,image_paths_json,created_at,updated_at) VALUES(?,?,?,?,'[]',?,?,?,?,'{}','[]',?,?)",
      [
        'Item $i',
        'Description $i',
        'CAT${i % 20}',
        'Brand ${i % 50}',
        100.0 + i,
        150.0 + i,
        i % 40,
        'Supplier ${i % 30}',
        iso(now),
        iso(now),
      ],
    );
  }
  for (var i = 1; i <= 20000; i++) {
    final installment = i % 20 == 0;
    final sold = now.subtract(Duration(hours: i * 3));
    batch.rawInsert(
      "INSERT INTO sale_records(item_id,item_name,category,quantity_sold,cost_price,sell_price,profit,customer_name,customer_phone,payment_type,installment_months,sold_colors_json,installment_image_paths_json,warranties_json,sold_at) VALUES(?,?,?,?,?,?,?,?,?,?,?,'[]','[]','{}',?)",
      [
        i % 2000 + 1,
        'Item ${i % 2000 + 1}',
        'CAT${i % 20}',
        1 + i % 3,
        100.0,
        160.0,
        60.0 * (1 + i % 3),
        'Customer $i',
        '0171${i.toString().padLeft(7, '0')}',
        installment ? 'installment' : 'direct',
        installment ? 12 : null,
        iso(sold),
      ],
    );
  }
  for (var i = 1; i <= 30000; i++) {
    batch.rawInsert(
      'INSERT INTO history_entries(item_name,action,details,created_at) VALUES(?,?,?,?)',
      [
        'Item ${i % 2000}',
        i.isEven ? 'Sold' : 'Edited',
        'Qty: 1, Sell: 160, Profit: 60, Customer: Customer $i',
        iso(now.subtract(Duration(minutes: i * 7))),
      ],
    );
  }
  await batch.commit(noResult: true);

  final sales = await db.query(
    'sale_records',
    where: "payment_type = 'installment'",
  );
  final b2 = db.batch();
  for (final s in sales) {
    final soldAt = DateTime.parse(s['sold_at'] as String);
    b2.rawInsert(
      "INSERT INTO installment_plans(sale_record_id,item_name,category,customer_name,image_paths_json,total_amount,down_payment,financed_amount,duration_months,monthly_amount,start_date,next_due_date,paid_months,remaining_months,total_paid,remaining_balance,status,created_at,updated_at) VALUES(?,?,?,?,'[]',1200,0,1200,12,100,?,?,0,12,0,1200,'active',?,?)",
      [
        s['id'],
        s['item_name'],
        s['category'],
        s['customer_name'],
        iso(soldAt),
        iso(soldAt.add(const Duration(days: 30))),
        iso(now),
        iso(now),
      ],
    );
  }
  await b2.commit(noResult: true);
  final plans = await db.query(
    'installment_plans',
    columns: ['id', 'start_date'],
  );
  final b3 = db.batch();
  for (final p in plans) {
    final start = DateTime.parse(p['start_date'] as String);
    for (var m = 1; m <= 12; m++) {
      final due = DateTime.utc(start.year, start.month + m, start.day);
      b3.rawInsert(
        "INSERT INTO installment_payments(installment_plan_id,installment_number,due_date,amount_due,amount_paid,status,created_at,updated_at) VALUES(?,?,?,100,?,?,?,?)",
        [
          p['id'],
          m,
          iso(due),
          m <= 2 ? 100.0 : 0.0,
          m <= 2 ? 'paid' : 'pending',
          iso(now),
          iso(now),
        ],
      );
    }
  }
  await b3.commit(noResult: true);
}

Future<void> time(String label, Future<Object?> Function() run) async {
  final sw = Stopwatch()..start();
  await run();
  // ignore: avoid_print
  print('${label.padRight(44)} ${sw.elapsedMilliseconds} ms');
}

void main() {
  setUp(AppDatabase.useInMemoryDatabaseForTesting);
  tearDown(AppDatabase.close);

  test('large shop timings', () async {
    await time('seed', seed);
    await time('items (2,000)', ItemRepository.fetchItems);
    await time('sales (20,000)', SaleRepository.fetchSaleRecords);
    await time('history (30,000)', HistoryRepository.fetchHistoryEntries);
    await time(
      'installment plans, first (1,000 + refresh)',
      InstallmentRepository.fetchInstallmentPlans,
    );
    await time(
      'installment plans, second',
      InstallmentRepository.fetchInstallmentPlans,
    );
    InstallmentLedger.resetRefreshCache();
    await time(
      'installment plans, next day',
      InstallmentRepository.fetchInstallmentPlans,
    );
    await time(
      'payments grouped (12,000)',
      InstallmentRepository.fetchPaymentsGroupedByPlan,
    );
    late AnalyticsInput input;
    await time(
      'analytics input load',
      () async => input = await AnalyticsService.loadInput(),
    );
    for (final period in AnalyticsPeriod.values) {
      await time(
        'analytics ${period.name}',
        () async => AnalyticsEngine.build(
          input: input,
          period: period,
          now: DateTime.now(),
        ),
      );
    }
    await time('csv sales', () => CsvExportService.build(CsvExportKind.sales));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
