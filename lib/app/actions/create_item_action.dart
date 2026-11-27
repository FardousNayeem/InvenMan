import 'package:invenman/app/core/item_rules.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/services/database/app_database.dart';
import 'package:invenman/services/repositories/history_repository.dart';
import 'package:invenman/services/repositories/item_repository.dart';

class CreateItemAction {
  const CreateItemAction._();

  static Future<void> execute(Item item) async {
    final normalizedItem = ItemRules.normalize(item);
    ItemRules.validate(normalizedItem);

    final dbClient = await AppDatabase.db;

    await dbClient.transaction((txn) async {
      final itemId = await ItemRepository.insertItemRowTxn(txn, normalizedItem);

      await HistoryRepository.logHistory(
        itemName: normalizedItem.name,
        action: 'Added',
        details: ItemRules.snapshot(normalizedItem),
        meta: {
          'eventType': 'item_created',
          'itemId': itemId,
          'name': normalizedItem.name,
          'category': normalizedItem.category,
          'brand': normalizedItem.brand,
          'colors': normalizedItem.colors,
          'quantity': normalizedItem.quantity,
          'costPrice': normalizedItem.costPrice,
          'sellingPrice': normalizedItem.sellingPrice,
          'supplier': normalizedItem.supplier,
          'warranties': normalizedItem.warranties,
          'imageCount': normalizedItem.imagePaths.length,
          'createdAt': normalizedItem.createdAt.toIso8601String(),
          'updatedAt': normalizedItem.updatedAt.toIso8601String(),
        },
        executor: txn,
      );
    });
  }
}
