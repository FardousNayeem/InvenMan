import 'package:flutter_test/flutter_test.dart';

import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/app/core/domain_constants.dart';
import 'package:invenman/app/providers/data_changes.dart';
import 'package:invenman/controllers/installment_details_controller.dart';
import 'package:invenman/controllers/installments_controller.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/services/database/app_database.dart';
import 'package:invenman/services/installment/installment_service.dart';
import 'package:invenman/services/inventory/inventory_service.dart';
import 'package:invenman/services/sales/sales_service.dart';

Future<void> _sellOnInstallment() async {
  final now = DateTime.now().toUtc();
  await InventoryService.insertItem(
    Item(
      name: 'Redmi Note 13',
      description: '',
      category: 'phone',
      costPrice: 700,
      sellingPrice: 1000,
      quantity: 5,
      supplier: '',
      createdAt: now,
      updatedAt: now,
    ),
  );
  final item = (await InventoryService.fetchItems()).single;
  await SalesService.sellItem(
    item: item,
    quantitySold: 1,
    sellPricePerUnit: 1000,
    paymentType: PaymentTypes.installment,
    installmentMonths: 4,
    downPayment: 200,
  );
}

Matcher _appError(String code) =>
    throwsA(isA<AppException>().having((e) => e.code, 'code', code));

void main() {
  setUp(AppDatabase.useInMemoryDatabaseForTesting);
  tearDown(AppDatabase.close);

  test('list controller loads, filters and searches plans', () async {
    await _sellOnInstallment();
    final c = InstallmentsController();
    addTearDown(c.dispose);

    expect(c.items, isNull);
    await c.refresh();
    expect(c.items, hasLength(1));
    expect(c.summary.totalPlans, 1);
    expect(c.summary.outstanding, 800);

    c.setStatusFilter(InstallmentStatusFilter.completed);
    expect(c.visibleItems, isEmpty);
    expect(c.filtering, isTrue);

    c.clearFilters();
    c.setSearchQuery('  REDMI ');
    expect(c.visibleItems, hasLength(1));
    c.setSearchQuery('nobody');
    expect(c.visibleItems, isEmpty);
  });

  test('list controller reloads when installments change', () async {
    final c = InstallmentsController();
    addTearDown(c.dispose);
    await c.refresh();
    expect(c.items, isEmpty);

    await _sellOnInstallment();
    DataChanges.instance.notify({DataScope.sales});
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(c.items, hasLength(1));
  });

  test(
    'details controller records a payment and rejects bad amounts',
    () async {
      await _sellOnInstallment();
      final plan = (await InstallmentService.fetchInstallmentPlans()).single;
      final c = InstallmentDetailsController(plan);
      addTearDown(c.dispose);
      await c.refresh();

      final first = c.payments.first;
      expect(c.paymentCeiling(first), 800);

      final today = DateTime.now();
      expect(
        () => c.recordPayment(
          payment: first,
          amount: null,
          paidDate: today,
          note: '',
        ),
        _appError('installment_payment_not_a_number'),
      );
      expect(
        () => c.recordPayment(
          payment: first,
          amount: 801,
          paidDate: today,
          note: '',
        ),
        _appError('installment_payment_over_ceiling'),
      );

      var notified = 0;
      void listener() => notified++;
      DataChanges.instance.addListener(listener);
      addTearDown(() => DataChanges.instance.removeListener(listener));

      final message = await c.recordPayment(
        payment: first,
        amount: 200,
        paidDate: today,
        note: 'cash',
      );
      expect(message, 'Payment saved.');
      expect(c.didChange, isTrue);
      expect(notified, 1);

      await c.refresh();
      expect(c.payments.first.isPaid, isTrue);
      expect(c.paidTowardInstallments, 200);
      expect(c.totalCollected, 400);

      expect(
        await c.recordPayment(
          payment: c.payments.first,
          amount: 0,
          paidDate: today,
          note: 'changed',
        ),
        'Note saved.',
      );
    },
  );
}
