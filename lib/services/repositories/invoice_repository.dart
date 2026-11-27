import 'package:sqflite/sqflite.dart' as sqflite;

import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/app/core/email_address.dart';
import 'package:invenman/models/installment_plan.dart';
import 'package:invenman/models/invoice.dart';
import 'package:invenman/models/sale_record.dart';
import 'package:invenman/services/database/app_database.dart';
import 'package:invenman/services/database/db_shared.dart';
import 'package:invenman/services/invoice/invoice_builder.dart';
import 'package:invenman/services/repositories/history_repository.dart';
import 'package:invenman/services/repositories/shop_profile_repository.dart';

class InvoiceRepository {
  const InvoiceRepository._();

  static const int maxDeliveryAttempts = 5;

  static Future<Invoice?> fetchBySaleIdTxn(
    sqflite.DatabaseExecutor db,
    int saleRecordId,
  ) async {
    final rows = await db.query(
      'invoices',
      where: 'sale_record_id = ?',
      whereArgs: [saleRecordId],
      limit: 1,
    );
    return rows.isEmpty ? null : Invoice.fromMap(rows.first);
  }

  static Future<Invoice?> fetchBySaleId(int saleRecordId) async =>
      fetchBySaleIdTxn(await AppDatabase.db, saleRecordId);

  static Future<Invoice?> fetchById(int id) async {
    final db = await AppDatabase.db;
    final rows = await db.query(
      'invoices',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Invoice.fromMap(rows.first);
  }

  /// Issues the invoice for a sale, or returns the existing one. Runs inside
  /// the caller's transaction so the sale and its invoice commit together.
  static Future<Invoice> issueForSaleTxn(
    sqflite.Transaction txn,
    int saleRecordId,
  ) async {
    final existing = await fetchBySaleIdTxn(txn, saleRecordId);
    if (existing != null) return existing;

    final saleRows = await txn.query(
      'sale_records',
      where: 'id = ?',
      whereArgs: [saleRecordId],
      limit: 1,
    );
    if (saleRows.isEmpty) {
      throw const AppException.notFound(
        code: 'sale_record_not_found',
        message: 'This sale no longer exists.',
      );
    }
    final sale = SaleRecord.fromMap(saleRows.first);

    double? listPrice;
    if (sale.itemId != null) {
      final itemRows = await txn.query(
        'items',
        columns: ['selling_price'],
        where: 'id = ?',
        whereArgs: [sale.itemId],
        limit: 1,
      );
      if (itemRows.isNotEmpty) {
        listPrice = (itemRows.first['selling_price'] as num).toDouble();
      }
    }

    final planRows = await txn.query(
      'installment_plans',
      where: 'sale_record_id = ?',
      whereArgs: [saleRecordId],
      limit: 1,
    );
    final plan = planRows.isEmpty
        ? null
        : InstallmentPlan.fromMap(planRows.first);

    final profile = await ShopProfileRepository.fetchTxn(txn);
    final number = await ShopProfileRepository.allocateInvoiceNumberTxn(txn);
    final now = DbShared.nowUtc();

    // Invoices for older sales are dated by the sale, not by today.
    final snapshot = InvoiceBuilder.build(
      invoiceNumber: number,
      issuedAt: sale.soldAt,
      profile: profile,
      sale: sale,
      listPrice: listPrice,
      plan: plan,
    );

    final id = await txn.insert('invoices', {
      'invoice_number': number,
      'sale_record_id': saleRecordId,
      'issued_at': sale.soldAt.toIso8601String(),
      'snapshot_json': snapshot.toJson(),
      'status': InvoiceStatuses.issued,
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    });

    if (profile.sendsAutomatically) {
      final recipients = <String, String>{};
      final buyerEmail = EmailAddress.normalize(sale.customerEmail);
      if (profile.emailBuyer && EmailAddress.isValid(buyerEmail)) {
        recipients[buyerEmail!] = DeliveryRoles.buyer;
      }
      final shopEmail = EmailAddress.normalize(profile.email);
      if (profile.emailShopCopy && EmailAddress.isValid(shopEmail)) {
        recipients.putIfAbsent(shopEmail!, () => DeliveryRoles.shop);
      }
      for (final entry in recipients.entries) {
        await _queueTxn(txn, id, entry.key, entry.value, now);
      }
    }

    await HistoryRepository.logHistory(
      itemName: sale.itemName,
      action: 'Invoice Issued',
      details: 'Invoice: $number',
      meta: {
        'eventType': 'invoice_issued',
        'invoiceId': id,
        'invoiceNumber': number,
        'saleRecordId': saleRecordId,
      },
      executor: txn,
    );

    return (await fetchBySaleIdTxn(txn, saleRecordId))!;
  }

  static Future<Invoice> issueForSale(int saleRecordId) async {
    final db = await AppDatabase.db;
    return db.transaction((txn) => issueForSaleTxn(txn, saleRecordId));
  }

  static Future<void> _queueTxn(
    sqflite.DatabaseExecutor txn,
    int invoiceId,
    String recipient,
    String role,
    DateTime now,
  ) {
    return txn.insert('invoice_deliveries', {
      'invoice_id': invoiceId,
      'recipient': recipient,
      'role': role,
      'status': DeliveryStatuses.pending,
      'attempts': 0,
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    });
  }

  /// Queues (or re-queues) an email of an existing invoice.
  static Future<void> queueDelivery({
    required int invoiceId,
    required String recipient,
    required String role,
  }) async {
    final address = EmailAddress.normalize(recipient);
    if (!EmailAddress.isValid(address)) {
      throw const AppException.validation(
        code: 'invoice_invalid_recipient',
        message: 'Enter a valid email address.',
      );
    }
    final db = await AppDatabase.db;
    final now = DbShared.nowUtc();
    await db.transaction((txn) async {
      final existing = await txn.query(
        'invoice_deliveries',
        where: 'invoice_id = ? AND recipient = ?',
        whereArgs: [invoiceId, address],
        limit: 1,
      );
      if (existing.isEmpty) {
        await _queueTxn(txn, invoiceId, address!, role, now);
      } else {
        await txn.update(
          'invoice_deliveries',
          {
            'status': DeliveryStatuses.pending,
            'attempts': 0,
            'last_error': null,
            'updated_at': now.toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: [existing.first['id']],
        );
      }
    });
  }

  static Future<List<InvoiceDelivery>> fetchDeliveries(int invoiceId) async {
    final db = await AppDatabase.db;
    final rows = await db.query(
      'invoice_deliveries',
      where: 'invoice_id = ?',
      whereArgs: [invoiceId],
      orderBy: 'id ASC',
    );
    return rows.map(InvoiceDelivery.fromMap).toList();
  }

  /// Pending rows, plus failed rows that still have attempts left.
  static Future<List<InvoiceDelivery>> fetchSendable({int? invoiceId}) async {
    final db = await AppDatabase.db;
    final rows = await db.query(
      'invoice_deliveries',
      where:
          "(status = 'pending' OR (status = 'failed' AND attempts < ?))"
          '${invoiceId == null ? '' : ' AND invoice_id = ?'}',
      whereArgs: [maxDeliveryAttempts, ?invoiceId],
      orderBy: 'id ASC',
    );
    return rows.map(InvoiceDelivery.fromMap).toList();
  }

  static Future<void> markDelivery(
    int deliveryId, {
    required bool sent,
    String? error,
  }) async {
    final db = await AppDatabase.db;
    final now = DbShared.nowUtc().toIso8601String();
    await db.rawUpdate(
      'UPDATE invoice_deliveries SET status = ?, attempts = attempts + 1, '
      'last_error = ?, sent_at = ?, updated_at = ? WHERE id = ?',
      [
        sent ? DeliveryStatuses.sent : DeliveryStatuses.failed,
        sent ? null : error,
        sent ? now : null,
        now,
        deliveryId,
      ],
    );
  }

  /// Invoices are kept when a sale is voided: an issued number must stay
  /// accounted for, so the invoice is marked void instead of deleted.
  static Future<void> voidForSaleTxn(
    sqflite.DatabaseExecutor txn,
    int saleRecordId,
  ) async {
    await txn.update(
      'invoices',
      {
        'status': InvoiceStatuses.voided,
        'updated_at': DbShared.nowUtc().toIso8601String(),
      },
      where: 'sale_record_id = ?',
      whereArgs: [saleRecordId],
    );
    await txn.delete(
      'invoice_deliveries',
      where:
          "status != 'sent' AND invoice_id IN (SELECT id FROM invoices WHERE sale_record_id = ?)",
      whereArgs: [saleRecordId],
    );
  }
}
