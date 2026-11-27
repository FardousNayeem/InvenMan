import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/app/core/app_normalizers.dart';
import 'package:invenman/app/core/item_rules.dart';
import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/services/database/app_database.dart';
import 'package:invenman/services/repositories/history_repository.dart';
import 'package:invenman/services/repositories/item_repository.dart';

class UpdateItemAction {
  const UpdateItemAction._();

  static Future<void> execute(Item item) async {
    if (item.id == null) {
      throw const AppException.validation(
        code: 'item_update_missing_id',
        message: 'Cannot update an item without an id.',
      );
    }

    final normalizedItem = ItemRules.normalize(item);
    ItemRules.validate(normalizedItem);

    final dbClient = await AppDatabase.db;

    await dbClient.transaction((txn) async {
      final previousItem = await ItemRepository.fetchItemByIdTxn(txn, item.id!);

      if (previousItem == null) {
        throw const AppException.notFound(
          code: 'item_not_found',
          message: 'This item no longer exists.',
        );
      }

      await ItemRepository.updateItemRowTxn(txn, normalizedItem);

      final historyName = previousItem.name;
      final details = _buildItemEditDetails(previousItem, normalizedItem);

      await HistoryRepository.logHistory(
        itemName: historyName,
        action: 'Edited',
        details: details,
        meta: {
          'eventType': 'item_updated',
          'itemId': normalizedItem.id,
          'nameBefore': previousItem.name,
          'nameAfter': normalizedItem.name,
          'categoryBefore': previousItem.category,
          'categoryAfter': normalizedItem.category,
          'brandBefore': previousItem.brand,
          'brandAfter': normalizedItem.brand,
          'colorsBefore': previousItem.colors,
          'colorsAfter': normalizedItem.colors,
          'quantityBefore': previousItem.quantity,
          'quantityAfter': normalizedItem.quantity,
          'costPriceBefore': previousItem.costPrice,
          'costPriceAfter': normalizedItem.costPrice,
          'sellingPriceBefore': previousItem.sellingPrice,
          'sellingPriceAfter': normalizedItem.sellingPrice,
          'supplierBefore': previousItem.supplier,
          'supplierAfter': normalizedItem.supplier,
          'warrantiesBefore': previousItem.warranties,
          'warrantiesAfter': normalizedItem.warranties,
          'imageCountBefore': previousItem.imagePaths.length,
          'imageCountAfter': normalizedItem.imagePaths.length,
          'updatedAt': normalizedItem.updatedAt.toIso8601String(),
        },
        executor: txn,
      );
    });
  }

  static bool _same(String a, String b) => a.trim() == b.trim();

  static String _arrow(String before, String after) => '$before -> $after';

  static bool _sameWarranties(Map<String, int> a, Map<String, int> b) {
    if (a.length != b.length) return false;

    for (final entry in a.entries) {
      if (b[entry.key] != entry.value) return false;
    }

    return true;
  }

  static bool _sameStringLists(List<String> a, List<String> b) {
    final normalizedA = AppNormalizers.colors(a);
    final normalizedB = AppNormalizers.colors(b);

    if (normalizedA.length != normalizedB.length) return false;

    for (var i = 0; i < normalizedA.length; i++) {
      if (normalizedA[i].toLowerCase() != normalizedB[i].toLowerCase()) {
        return false;
      }
    }

    return true;
  }

  static String _buildItemEditDetails(Item before, Item after) {
    final changes = <String>[];

    if (!_same(before.name, after.name)) {
      changes.add('Name: ${_arrow(before.name, after.name)}');
    }

    if (!_same(before.description, after.description)) {
      final beforeDesc = before.description.trim().isEmpty
          ? 'Empty'
          : 'Updated';
      final afterDesc = after.description.trim().isEmpty ? 'Empty' : 'Updated';

      changes.add('Description: ${_arrow(beforeDesc, afterDesc)}');
    }

    if (!_same(before.category, after.category)) {
      changes.add('Category: ${_arrow(before.category, after.category)}');
    }

    if (!_same(before.brand, after.brand)) {
      changes.add(
        'Brand: ${_arrow(ItemRules.formatBrand(before.brand), ItemRules.formatBrand(after.brand))}',
      );
    }

    if (!_sameStringLists(before.colors, after.colors)) {
      changes.add(
        'Colors: ${_arrow(ItemRules.formatColors(before.colors), ItemRules.formatColors(after.colors))}',
      );
    }

    if (before.quantity != after.quantity) {
      changes.add('Qty: ${_arrow('${before.quantity}', '${after.quantity}')}');
    }

    if (!MoneyUtils.same(before.costPrice, after.costPrice)) {
      changes.add(
        'Cost: ${_arrow(MoneyUtils.text(before.costPrice), MoneyUtils.text(after.costPrice))}',
      );
    }

    if (!MoneyUtils.same(before.sellingPrice, after.sellingPrice)) {
      changes.add(
        'Sell: ${_arrow(MoneyUtils.text(before.sellingPrice), MoneyUtils.text(after.sellingPrice))}',
      );
    }

    if (!_same(before.supplier, after.supplier)) {
      changes.add(
        'Supplier: ${_arrow(ItemRules.formatSupplier(before.supplier), ItemRules.formatSupplier(after.supplier))}',
      );
    }

    if (!_sameWarranties(before.warranties, after.warranties)) {
      changes.add(
        'Warranties: ${_arrow(ItemRules.formatWarranties(before.warranties), ItemRules.formatWarranties(after.warranties))}',
      );
    }

    if (before.imagePaths.length != after.imagePaths.length) {
      changes.add(
        'Images: ${_arrow('${before.imagePaths.length}', '${after.imagePaths.length}')}',
      );
    }

    if (changes.isEmpty) {
      return 'No tracked fields changed.';
    }

    return changes.join(', ');
  }
}
