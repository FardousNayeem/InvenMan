import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/app/providers/data_changes.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/services/inventory/inventory_service.dart';

/// Item writes shared by the inventory list and the details screen. Each one
/// tells [DataChanges] so every mounted page reloads.
class InventoryActions {
  const InventoryActions._();

  static const Set<DataScope> scopes = {DataScope.inventory, DataScope.history};

  static void notifyChanged() => DataChanges.instance.notify(scopes);

  static Future<void> restock(
    Item item, {
    required int units,
    double? costPrice,
    String? note,
  }) async {
    await InventoryService.restockItem(
      itemId: _requireId(item),
      quantityAdded: units,
      costPrice: costPrice,
      note: note,
    );
    notifyChanged();
  }

  static Future<void> delete(Item item) async {
    await InventoryService.deleteItem(_requireId(item), item.name);
    notifyChanged();
  }

  static int _requireId(Item item) {
    final id = item.id;
    if (id == null) {
      throw const AppException.notFound(
        code: 'item_not_saved',
        message: 'This item has not been saved yet.',
      );
    }
    return id;
  }
}
