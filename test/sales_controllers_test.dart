import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/app/core/domain_constants.dart';
import 'package:invenman/app/providers/data_changes.dart';
import 'package:invenman/controllers/sales_controller.dart';
import 'package:invenman/controllers/sell_form_controller.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/services/database/app_database.dart';
import 'package:invenman/services/inventory/inventory_service.dart';
import 'package:invenman/services/sales/sales_service.dart';

Future<Item> _createItem(String name, {double cost = 700}) async {
  final now = DateTime.now().toUtc();
  await InventoryService.insertItem(
    Item(
      name: name,
      description: '',
      category: 'phone',
      costPrice: cost,
      sellingPrice: 1000,
      quantity: 10,
      supplier: '',
      createdAt: now,
      updatedAt: now,
    ),
  );
  return (await InventoryService.fetchItems()).firstWhere(
    (i) => i.name == name,
  );
}

Future<void> _sell(Item item, double price, {String? customer}) {
  return SalesService.sellItem(
    item: item,
    quantitySold: 1,
    sellPricePerUnit: price,
    customerName: customer,
    paymentType: PaymentTypes.direct,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(AppDatabase.useInMemoryDatabaseForTesting);
  tearDown(AppDatabase.close);

  group('SalesController', () {
    test('loads, searches, sorts and totals the shown sales', () async {
      final phone = await _createItem('Redmi');
      final tab = await _createItem('Tab', cost: 400);
      await _sell(phone, 950, customer: 'Rahim');
      await _sell(tab, 500);

      final c = SalesController();
      addTearDown(c.dispose);
      await c.load();

      expect(c.sales.length, 2);
      expect(c.revenue, 1450);
      expect(c.profit, 350);

      c.setSort(SalesSort.priceAsc);
      expect(c.sales.first.itemName, 'Tab');

      c.setQuery('rahim');
      expect(c.sales.single.itemName, 'Redmi');
      expect(c.unitsSold, 1);

      c.cancelSearch();
      expect(c.sales.length, 2);
      expect(c.sortBy, SalesSort.newest);
    });

    test('reloads when DataChanges touches sales only', () async {
      final item = await _createItem('Redmi');
      final c = SalesController();
      addTearDown(c.dispose);
      await c.load();
      expect(c.sales, isEmpty);

      await _sell(item, 950);
      DataChanges.instance.notify({DataScope.inventory});
      expect(c.loading, isFalse);

      final reloaded = Completer<void>();
      c.addListener(() {
        if (!c.loading && !reloaded.isCompleted) reloaded.complete();
      });
      DataChanges.instance.notify({DataScope.sales});
      expect(c.loading, isTrue);
      await reloaded.future;
      expect(c.sales.length, 1);
    });
  });

  group('SellFormController', () {
    test('installment maths and validation', () async {
      final c = SellFormController(await _createItem('Redmi'));
      addTearDown(c.dispose);

      c.quantity.text = '2';
      c.sellPrice.text = '900';
      c.setPaymentType(PaymentTypes.installment);
      c.installmentMonths.text = '4';
      c.downPayment.text = '200';

      expect(c.total, 1800);
      expect(c.estimatedProfit, 400);
      expect(c.financed, 1600);
      expect(c.monthly, 400);
      expect(c.validateMonths('121'), isNotNull);
      expect(c.validateMonths('120'), isNull);
      expect(c.validateDownPayment('-1'), isNotNull);
      expect(c.validateDownPayment('1800'), isNotNull);
      expect(c.validateQuantity('11'), 'Only 10 in stock');

      c.setPaymentType(PaymentTypes.direct);
      expect(c.financed, 1800);
      expect(c.validateMonths(''), isNull);
    });

    test('a declined below-cost sale records nothing', () async {
      final c = SellFormController(await _createItem('Redmi'));
      addTearDown(c.dispose);
      c.sellPrice.text = '600';

      var asked = false;
      final outcome = await c.submit(
        confirmLoss: () async {
          asked = true;
          return false;
        },
      );
      expect(asked, isTrue);
      expect(outcome, isNull);
      expect(await SalesService.fetchSaleRecords(), isEmpty);
    });

    test('submit records the sale and announces it', () async {
      final c = SellFormController(await _createItem('Redmi'));
      addTearDown(c.dispose);
      final before = DataChanges.instance.revision;

      final outcome = await c.submit(confirmLoss: () async => true);
      expect(outcome, isNotNull);
      expect(DataChanges.instance.revision, before + 1);
      expect(DataChanges.instance.affects(DataScope.inventory), isTrue);
      expect((await SalesService.fetchSaleRecords()).length, 1);
    });

    test('a colored item needs a sold color', () async {
      final item = (await _createItem(
        'Redmi',
      )).copyWith(colors: ['Black', 'Blue']);
      final c = SellFormController(item);
      addTearDown(c.dispose);
      expect(
        () => c.submit(confirmLoss: () async => true),
        throwsA(isA<AppException>()),
      );
    });
  });
}
