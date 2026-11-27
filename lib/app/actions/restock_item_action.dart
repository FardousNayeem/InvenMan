import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/app/core/item_rules.dart';
import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/services/database/app_database.dart';
import 'package:invenman/services/database/db_shared.dart';
import 'package:invenman/services/repositories/history_repository.dart';
import 'package:invenman/services/repositories/item_repository.dart';

class RestockItemAction {
  const RestockItemAction._();

  /// Adds [quantityAdded] units. A new [costPrice] replaces the stored one
  /// (no averaging: the app tracks one cost per item).
  static Future<void> execute({
    required int itemId,
    required int quantityAdded,
    double? costPrice,
    String? note,
  }) async {
    if (quantityAdded <= 0) {
      throw const AppException.validation(
        code: 'restock_invalid_quantity',
        message: 'Enter how many units arrived.',
      );
    }

    final dbClient = await AppDatabase.db;

    await dbClient.transaction((txn) async {
      final item = await ItemRepository.fetchItemByIdTxn(txn, itemId);
      if (item == null) {
        throw const AppException.notFound(
          code: 'item_not_found',
          message: 'This item no longer exists.',
        );
      }

      final newQuantity = item.quantity + quantityAdded;
      final newCost = costPrice == null
          ? item.costPrice
          : MoneyUtils.round(costPrice);

      ItemRules.validate(
        item.copyWith(quantity: newQuantity, costPrice: newCost),
      );

      final now = DbShared.nowUtc();
      await txn.update(
        'items',
        {
          'quantity': newQuantity,
          'cost_price': newCost,
          'updated_at': now.toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [itemId],
      );

      final trimmedNote = note?.trim() ?? '';
      final details = StringBuffer()
        ..write('Added: $quantityAdded')
        ..write(', Stock: ${item.quantity} -> $newQuantity');
      if (!MoneyUtils.same(newCost, item.costPrice)) {
        details.write(
          ', Cost: ${MoneyUtils.text(item.costPrice)} -> ${MoneyUtils.text(newCost)}',
        );
      }
      if (trimmedNote.isNotEmpty) details.write(', Note: $trimmedNote');

      await HistoryRepository.logHistory(
        itemName: item.name,
        action: 'Restocked',
        details: details.toString(),
        meta: {
          'eventType': 'item_restocked',
          'itemId': itemId,
          'quantityAdded': quantityAdded,
          'stockBefore': item.quantity,
          'stockAfter': newQuantity,
          'costPriceBefore': item.costPrice,
          'costPriceAfter': newCost,
          if (trimmedNote.isNotEmpty) 'note': trimmedNote,
        },
        executor: txn,
      );
    });
  }
}
