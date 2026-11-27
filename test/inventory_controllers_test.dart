import 'package:flutter_test/flutter_test.dart';

import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/app/providers/data_changes.dart';
import 'package:invenman/controllers/inventory_controller.dart';
import 'package:invenman/controllers/item_details_controller.dart';
import 'package:invenman/controllers/item_form_controller.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/services/database/app_database.dart';
import 'package:invenman/services/inventory/inventory_service.dart';

Item _item(String name, {int quantity = 5, double cost = 700}) {
  final now = DateTime.now().toUtc();
  return Item(
    name: name,
    description: '',
    category: 'phone',
    costPrice: cost,
    sellingPrice: 1000,
    quantity: quantity,
    supplier: '',
    createdAt: now,
    updatedAt: now,
  );
}

ItemFormValues _values({String cost = '700', String quantity = '3'}) {
  return ItemFormValues(
    name: 'Walton fridge',
    description: '',
    category: 'fridge',
    brand: 'walton',
    supplier: '',
    costPrice: cost,
    sellingPrice: '1000',
    quantity: quantity,
  );
}

Future<Item> _byName(String name) async =>
    (await InventoryService.fetchItems()).singleWhere((i) => i.name == name);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(AppDatabase.useInMemoryDatabaseForTesting);
  tearDown(AppDatabase.close);

  test('list filters by stock, search and reports totals', () async {
    await InventoryService.insertItem(_item('Alpha', quantity: 0));
    await InventoryService.insertItem(_item('Beta', quantity: 2, cost: 100));
    await InventoryService.insertItem(_item('Gamma', quantity: 10, cost: 50));

    final c = InventoryController();
    await c.refresh();

    final all = c.view(3);
    expect(all.totalItems, 3);
    expect(all.totalUnits, 12);
    expect(all.stockValue, 700);
    expect(all.lowCount, 1);
    expect(all.outCount, 1);

    c.setStockFilter(InventoryStockFilter.low);
    expect(c.view(3).items.map((i) => i.name), ['Beta']);
    expect(c.view(10).items.map((i) => i.name), ['Beta', 'Gamma']);

    c.setStockFilter(InventoryStockFilter.all);
    c.setQuery('  GAM ');
    expect(c.view(3).items.map((i) => i.name), ['Gamma']);
    c.dispose();
  });

  test('list reloads when inventory changes', () async {
    final c = InventoryController();
    await c.refresh();
    expect(c.allItems, isEmpty);

    await InventoryService.insertItem(_item('Alpha'));
    DataChanges.instance.notify({DataScope.sales});
    await pumpEventQueue();
    expect(c.allItems, isEmpty);

    DataChanges.instance.notify({DataScope.inventory});
    await pumpEventQueue();
    expect(c.allItems, hasLength(1));
    c.dispose();
  });

  test('details restock refreshes the item', () async {
    await InventoryService.insertItem(_item('Alpha', quantity: 2));
    final c = ItemDetailsController(await _byName('Alpha'));

    await c.restock(units: 3);
    expect(c.item.quantity, 5);
    c.dispose();
  });

  test('details delete here is not reported as missing', () async {
    await InventoryService.insertItem(_item('Alpha'));
    final c = ItemDetailsController(await _byName('Alpha'));

    await c.delete();
    await pumpEventQueue();
    expect(c.isDeleted, isTrue);
    expect(c.isMissing, isFalse);
    c.dispose();
  });

  test('details notices an item deleted elsewhere', () async {
    await InventoryService.insertItem(_item('Alpha'));
    final item = await _byName('Alpha');
    final c = ItemDetailsController(item);

    await InventoryService.deleteItem(item.id!, item.name);
    await c.refresh();
    expect(c.isMissing, isTrue);
    c.dispose();
  });

  test('form validators keep the existing rules', () {
    expect(
      ItemFormController.validateCost('1200', '1000'),
      'Cannot be more than MRP',
    );
    expect(ItemFormController.validateCost('-1', '1000'), 'Cannot be negative');
    expect(ItemFormController.validateMrp('0'), 'Must be more than 0');
    expect(
      ItemFormController.validateQuantity('1000001'),
      'Use 0 to 1,000,000',
    );
    expect(ItemFormController.validateQuantity('0'), isNull);
  });

  test('form saves once and rejects bad warranties', () async {
    final form = ItemFormController();
    form.addWarranty();
    form.warranties.single.name.text = 'Compressor';
    form.warranties.single.months.text = '0';
    await expectLater(form.save(_values()), throwsA(isA<AppException>()));
    expect(form.canSubmit, isTrue);

    form.warranties.single.months.text = '12';
    expect(form.addColor(' black '), isTrue);
    expect(await form.save(_values()), isTrue);
    expect(await form.save(_values()), isFalse);

    final saved = await _byName('Walton fridge');
    expect(saved.category, 'FRIDGE');
    expect(saved.warranties, {'Compressor': 12});
    expect(saved.quantity, 3);
    expect(saved.colors, hasLength(1));
    form.dispose();
  });

  test('suggestions put prefix matches first and skip exact ones', () {
    final saved = ['Walton', 'Samsung', 'LG', 'Waltonix'];
    expect(ItemFormController.filterSuggestions(saved, 'walton'), ['Waltonix']);
    expect(ItemFormController.filterSuggestions(saved, 'sun'), ['Samsung']);
    expect(ItemFormController.hasExactMatch(saved, 'lg'), isTrue);
  });
}
