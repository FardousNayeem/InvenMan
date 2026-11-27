import 'package:flutter_test/flutter_test.dart';

import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/app/core/domain_constants.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/services/database/app_database.dart';
import 'package:invenman/services/installment/installment_ledger.dart';
import 'package:invenman/services/installment/installment_service.dart';
import 'package:invenman/services/inventory/inventory_service.dart';
import 'package:invenman/services/repositories/history_repository.dart';
import 'package:invenman/services/sales/sales_service.dart';

Item _item({int quantity = 5, double cost = 700, double mrp = 1000}) {
  final now = DateTime.now().toUtc();
  return Item(
    name: '  Redmi   Note 13 ',
    description: '',
    category: 'phone',
    costPrice: cost,
    sellingPrice: mrp,
    quantity: quantity,
    supplier: '',
    createdAt: now,
    updatedAt: now,
  );
}

Future<Item> _createItem({int quantity = 5}) async {
  await InventoryService.insertItem(_item(quantity: quantity));
  return (await InventoryService.fetchItems()).single;
}

Matcher _appError(String code) =>
    throwsA(isA<AppException>().having((e) => e.code, 'code', code));

void main() {
  setUp(AppDatabase.useInMemoryDatabaseForTesting);
  tearDown(AppDatabase.close);

  group('items', () {
    test('create normalizes name and category', () async {
      final item = await _createItem();
      expect(item.name, 'Redmi Note 13');
      expect(item.category, 'PHONE');
    });

    test('create rejects blank name and negative stock', () async {
      expect(
        () => InventoryService.insertItem(_item().copyWith(name: '  ')),
        _appError('item_missing_name'),
      );
      expect(
        () => InventoryService.insertItem(_item(quantity: -1)),
        _appError('item_invalid_quantity'),
      );
    });

    test('restock adds units, updates cost and logs history', () async {
      final item = await _createItem(quantity: 2);
      await InventoryService.restockItem(
        itemId: item.id!,
        quantityAdded: 8,
        costPrice: 650,
      );

      final after = await InventoryService.fetchItemById(item.id!);
      expect(after!.quantity, 10);
      expect(after.costPrice, 650);

      final history = await HistoryRepository.fetchHistoryEntries();
      expect(history.first.action, 'Restocked');
      expect(history.first.details, contains('Stock: 2 -> 10'));
    });

    test('restock rejects zero units', () async {
      final item = await _createItem();
      expect(
        () => InventoryService.restockItem(itemId: item.id!, quantityAdded: 0),
        _appError('restock_invalid_quantity'),
      );
    });
  });

  group('selling', () {
    test('uses current stock, not the caller snapshot', () async {
      final stale = await _createItem(quantity: 3);

      await SalesService.sellItem(
        item: stale,
        quantitySold: 2,
        sellPricePerUnit: 950,
        paymentType: PaymentTypes.direct,
      );

      // Same stale object again: 3 in the snapshot, 1 in the database.
      await expectLater(
        SalesService.sellItem(
          item: stale,
          quantitySold: 2,
          sellPricePerUnit: 950,
          paymentType: PaymentTypes.direct,
        ),
        _appError('sell_item_insufficient_stock'),
      );

      final after = await InventoryService.fetchItemById(stale.id!);
      expect(after!.quantity, 1);
      expect((await SalesService.fetchSaleRecords()).length, 1);
    });

    test('rejects zero or negative sell price', () async {
      final item = await _createItem();
      expect(
        () => SalesService.sellItem(
          item: item,
          quantitySold: 1,
          sellPricePerUnit: -5,
          paymentType: PaymentTypes.direct,
        ),
        _appError('sell_item_invalid_price'),
      );
    });

    test('installment with zero down payment builds a full schedule', () async {
      final item = await _createItem();
      await SalesService.sellItem(
        item: item,
        quantitySold: 1,
        sellPricePerUnit: 1000,
        paymentType: PaymentTypes.installment,
        installmentMonths: 3,
        downPayment: 0,
      );

      final plan = (await InstallmentService.fetchInstallmentPlans()).single;
      expect(plan.financedAmount, 1000);
      expect(plan.remainingBalance, 1000);

      final payments = await InstallmentService.fetchInstallmentPayments(
        plan.id!,
      );
      expect(payments.map((p) => p.amountDue), [334, 333, 333]);
      expect(payments.every((p) => p.isPending), isTrue);
    });
  });

  group('installment payments', () {
    Future<int> planWithSchedule() async {
      final item = await _createItem();
      await SalesService.sellItem(
        item: item,
        quantitySold: 1,
        sellPricePerUnit: 1000,
        paymentType: PaymentTypes.installment,
        installmentMonths: 4,
        downPayment: 200,
      );
      return (await InstallmentService.fetchInstallmentPlans()).single.id!;
    }

    test('overpaying one month lowers the later months', () async {
      final planId = await planWithSchedule();
      var payments = await InstallmentService.fetchInstallmentPayments(planId);
      expect(payments.map((p) => p.amountDue), [200, 200, 200, 200]);

      await InstallmentService.saveInstallmentPayment(
        installmentPaymentId: payments.first.id!,
        amountPaid: 500,
        paidDate: DateTime.now(),
      );

      payments = await InstallmentService.fetchInstallmentPayments(planId);
      expect(payments.first.amountDue, 200);
      expect(payments.first.isPaid, isTrue);
      expect(payments.skip(1).map((p) => p.amountDue), [100, 100, 100]);

      final plan = await InstallmentService.fetchInstallmentPlanById(planId);
      expect(plan!.totalPaid, 700);
      expect(plan.remainingBalance, 300);
    });

    test('a note-only save keeps the earlier paid date', () async {
      final planId = await planWithSchedule();
      final first = (await InstallmentService.fetchInstallmentPayments(
        planId,
      )).first;
      final paidOn = DateTime.now().subtract(const Duration(days: 2));

      await InstallmentService.saveInstallmentPayment(
        installmentPaymentId: first.id!,
        amountPaid: 100,
        paidDate: paidOn,
      );
      await InstallmentService.saveInstallmentPayment(
        installmentPaymentId: first.id!,
        amountPaid: 0,
        paidDate: null,
        note: 'Paid in cash at the shop',
      );

      final row = (await InstallmentService.fetchInstallmentPayments(
        planId,
      )).first;
      expect(row.amountPaid, 100);
      expect(row.note, 'Paid in cash at the shop');
      expect(row.paidDate, DateTime.utc(paidOn.year, paidOn.month, paidOn.day));
    });

    test('rejects overpaying the whole plan and future paid dates', () async {
      final planId = await planWithSchedule();
      final first = (await InstallmentService.fetchInstallmentPayments(
        planId,
      )).first;

      expect(
        () => InstallmentService.saveInstallmentPayment(
          installmentPaymentId: first.id!,
          amountPaid: 801,
          paidDate: DateTime.now(),
        ),
        _appError('installment_payment_exceeds_remaining_balance'),
      );
      expect(
        () => InstallmentService.saveInstallmentPayment(
          installmentPaymentId: first.id!,
          amountPaid: 100,
          paidDate: DateTime.now().add(const Duration(days: 3)),
        ),
        _appError('installment_payment_future_date'),
      );
    });

    test(
      'reading a plan does not touch updated_at when nothing changed',
      () async {
        final planId = await planWithSchedule();
        final before = await InstallmentService.fetchInstallmentPlanById(
          planId,
        );
        await Future<void>.delayed(const Duration(milliseconds: 5));
        await InstallmentService.fetchInstallmentPlans();
        final after = await InstallmentService.fetchInstallmentPlanById(planId);
        expect(after!.updatedAt, before!.updatedAt);
      },
    );
  });

  group('row status', () {
    final today = DateTime.utc(2026, 11, 9);

    test('due today is pending, not overdue', () {
      expect(
        InstallmentLedger.paymentRowStatus(
          dueDate: DateTime.utc(2026, 11, 9),
          amountDue: 100,
          amountPaid: 0,
          today: today,
        ),
        InstallmentPaymentStatuses.pending,
      );
    });

    test('due yesterday is overdue', () {
      expect(
        InstallmentLedger.paymentRowStatus(
          dueDate: DateTime.utc(2026, 11, 8),
          amountDue: 100,
          amountPaid: 0,
          today: today,
        ),
        InstallmentPaymentStatuses.overdue,
      );
    });
  });

  group('voiding a sale', () {
    test('returns stock and removes the plan', () async {
      final item = await _createItem(quantity: 4);
      await SalesService.sellItem(
        item: item,
        quantitySold: 3,
        sellPricePerUnit: 1000,
        paymentType: PaymentTypes.installment,
        installmentMonths: 2,
        downPayment: 500,
      );
      final sale = (await SalesService.fetchSaleRecords()).single;

      await SalesService.voidSale(
        saleRecordId: sale.id!,
        restock: true,
        reason: 'Entered twice',
      );

      expect((await InventoryService.fetchItemById(item.id!))!.quantity, 4);
      expect(await SalesService.fetchSaleRecords(), isEmpty);
      expect(await InstallmentService.fetchInstallmentPlans(), isEmpty);
      expect(
        (await HistoryRepository.fetchHistoryEntries()).first.action,
        'Sale Voided',
      );
    });

    test('can leave stock unchanged', () async {
      final item = await _createItem(quantity: 4);
      await SalesService.sellItem(
        item: item,
        quantitySold: 1,
        sellPricePerUnit: 900,
        paymentType: PaymentTypes.direct,
      );
      final sale = (await SalesService.fetchSaleRecords()).single;

      await SalesService.voidSale(saleRecordId: sale.id!, restock: false);
      expect((await InventoryService.fetchItemById(item.id!))!.quantity, 3);
    });
  });

  group('daily status refresh', () {
    test('a pending month past its due day turns the plan overdue', () async {
      final item = await _createItem();
      await SalesService.sellItem(
        item: item,
        quantitySold: 1,
        sellPricePerUnit: 1000,
        paymentType: PaymentTypes.installment,
        installmentMonths: 3,
        downPayment: 100,
      );
      final plan = (await InstallmentService.fetchInstallmentPlans()).single;
      expect(plan.status, InstallmentPlanStatuses.active);

      // Move the first due date into the past, as if a month went by, and
      // drop the same-day cache as the date change at midnight would.
      final db = await AppDatabase.db;
      await db.update(
        'installment_payments',
        {'due_date': DateTime.utc(2020, 1, 1).toIso8601String()},
        where: 'installment_plan_id = ? AND installment_number = 1',
        whereArgs: [plan.id],
      );
      InstallmentLedger.resetRefreshCache();

      final refreshed =
          (await InstallmentService.fetchInstallmentPlans()).single;
      expect(refreshed.status, InstallmentPlanStatuses.overdue);
      final rows = await InstallmentService.fetchInstallmentPayments(plan.id!);
      expect(rows.first.isOverdue, isTrue);
    });
  });
}
