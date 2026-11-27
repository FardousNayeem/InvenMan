import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/models/installment_plan.dart';
import 'package:invenman/models/sale_record.dart';
import 'package:invenman/services/database/app_database.dart';
import 'package:invenman/services/database/db_shared.dart';
import 'package:invenman/services/media/image_service.dart';
import 'package:invenman/services/repositories/history_repository.dart';
import 'package:invenman/services/repositories/invoice_repository.dart';

class VoidSaleAction {
  const VoidSaleAction._();

  /// Removes a sale recorded by mistake. Its units go back to stock when the
  /// item still exists, and its installment plan and payments go with it.
  static Future<void> execute({
    required int saleRecordId,
    required bool restock,
    String? reason,
  }) async {
    final dbClient = await AppDatabase.db;
    final documentPaths = <String>{};

    await dbClient.transaction((txn) async {
      final saleMaps = await txn.query(
        'sale_records',
        where: 'id = ?',
        whereArgs: [saleRecordId],
        limit: 1,
      );
      if (saleMaps.isEmpty) {
        throw const AppException.notFound(
          code: 'sale_record_not_found',
          message: 'This sale no longer exists.',
        );
      }
      final sale = SaleRecord.fromMap(saleMaps.first);
      documentPaths.addAll(sale.installmentImagePaths);

      final planMaps = await txn.query(
        'installment_plans',
        where: 'sale_record_id = ?',
        whereArgs: [saleRecordId],
        limit: 1,
      );
      final plan = planMaps.isEmpty
          ? null
          : InstallmentPlan.fromMap(planMaps.first);
      if (plan != null) documentPaths.addAll(plan.installmentImagePaths);

      var restocked = false;
      int? stockBefore;
      if (restock && sale.itemId != null) {
        final itemRows = await txn.query(
          'items',
          columns: ['quantity'],
          where: 'id = ?',
          whereArgs: [sale.itemId],
          limit: 1,
        );
        if (itemRows.isNotEmpty) {
          stockBefore = itemRows.first['quantity'] as int;
          await txn.update(
            'items',
            {
              'quantity': stockBefore + sale.quantitySold,
              'updated_at': DbShared.nowUtc().toIso8601String(),
            },
            where: 'id = ?',
            whereArgs: [sale.itemId],
          );
          restocked = true;
        }
      }

      // Explicit deletes: databases upgraded from early versions may have
      // tables created without the foreign keys.
      if (plan != null) {
        await txn.delete(
          'installment_payments',
          where: 'installment_plan_id = ?',
          whereArgs: [plan.id],
        );
        await txn.delete(
          'installment_plans',
          where: 'id = ?',
          whereArgs: [plan.id],
        );
      }

      await InvoiceRepository.voidForSaleTxn(txn, saleRecordId);

      await txn.delete(
        'sale_records',
        where: 'id = ?',
        whereArgs: [saleRecordId],
      );

      final trimmedReason = reason?.trim() ?? '';
      final total = MoneyUtils.round(sale.sellPrice * sale.quantitySold);
      final details = StringBuffer()
        ..write('Qty: ${sale.quantitySold}')
        ..write(', Total: ${MoneyUtils.text(total)}')
        ..write(', Payment: ${sale.paymentType}');
      if (restocked) {
        details.write(
          ', Stock: $stockBefore -> ${stockBefore! + sale.quantitySold}',
        );
      } else {
        details.write(', Stock: not returned');
      }
      if (plan != null) {
        details.write(
          ', Plan removed, Collected: ${MoneyUtils.text(plan.totalPaid)}',
        );
      }
      if (trimmedReason.isNotEmpty) details.write(', Reason: $trimmedReason');

      await HistoryRepository.logHistory(
        itemName: sale.itemName,
        action: 'Sale Voided',
        details: details.toString(),
        meta: {
          'eventType': 'sale_voided',
          'saleRecordId': saleRecordId,
          'itemId': sale.itemId,
          'quantitySold': sale.quantitySold,
          'totalSaleAmount': total,
          'restocked': restocked,
          'installmentPlanId': plan?.id,
          'collectedOnPlan': plan?.totalPaid,
          'customerName': sale.customerName,
          if (trimmedReason.isNotEmpty) 'reason': trimmedReason,
        },
        executor: txn,
      );
    });

    if (documentPaths.isNotEmpty) {
      await ImageService.deleteImageFiles(documentPaths);
    }
  }
}
