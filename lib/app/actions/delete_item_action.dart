import 'package:invenman/app/core/item_rules.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/services/database/app_database.dart';
import 'package:invenman/services/media/image_service.dart';
import 'package:invenman/services/repositories/history_repository.dart';
import 'package:invenman/services/repositories/item_repository.dart';

class DeleteItemAction {
  const DeleteItemAction._();

  static Future<void> execute(int id, String name) async {
    final dbClient = await AppDatabase.db;
    Item? previousItem;

    await dbClient.transaction((txn) async {
      previousItem = await ItemRepository.fetchItemByIdTxn(txn, id);

      await ItemRepository.deleteItemRowTxn(txn, id);

      await HistoryRepository.logHistory(
        itemName: name,
        action: 'Deleted',
        details: previousItem == null
            ? 'Item deleted from inventory'
            : ItemRules.snapshot(previousItem!),
        meta: {
          'eventType': 'item_deleted',
          'itemId': id,
          'name': name,
          if (previousItem != null) ...ItemRules.snapshotMeta(previousItem!),
        },
        executor: txn,
      );
    });

    // Product photos belong to the item row only; sale records keep their own
    // text snapshot, so the files can go once the delete has committed.
    final paths = previousItem?.imagePaths ?? const <String>[];
    if (paths.isNotEmpty) {
      await ImageService.deleteImageFiles(paths);
    }
  }
}
