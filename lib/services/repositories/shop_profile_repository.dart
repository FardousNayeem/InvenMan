import 'package:sqflite/sqflite.dart' as sqflite;

import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/app/core/email_address.dart';
import 'package:invenman/models/shop_profile.dart';
import 'package:invenman/services/database/app_database.dart';
import 'package:invenman/services/database/db_shared.dart';

class ShopProfileRepository {
  const ShopProfileRepository._();

  static Future<ShopProfile> fetchTxn(sqflite.DatabaseExecutor db) async {
    final rows = await db.query('shop_profile', where: 'id = 1', limit: 1);
    return rows.isEmpty ? ShopProfile.empty() : ShopProfile.fromMap(rows.first);
  }

  static Future<ShopProfile> fetch() async => fetchTxn(await AppDatabase.db);

  static Future<void> _ensureRowTxn(sqflite.DatabaseExecutor db) async {
    await db.insert('shop_profile', {
      'id': 1,
      'updated_at': DbShared.nowUtc().toIso8601String(),
    }, conflictAlgorithm: sqflite.ConflictAlgorithm.ignore);
  }

  static void validate(ShopProfile p) {
    if (p.email.trim().isNotEmpty && !EmailAddress.isValid(p.email)) {
      throw const AppException.validation(
        code: 'profile_invalid_email',
        message: 'Shop email is not a valid address.',
      );
    }
    if (!RegExp(r'^[A-Za-z0-9-]{1,12}$').hasMatch(p.invoicePrefix.trim())) {
      throw const AppException.validation(
        code: 'profile_invalid_prefix',
        message: 'Invoice prefix can use letters, numbers and "-", up to 12.',
      );
    }
    if (p.currencyLabel.trim().isEmpty || p.currencyLabel.trim().length > 6) {
      throw const AppException.validation(
        code: 'profile_invalid_currency',
        message: 'Currency label must be 1 to 6 characters, for example Tk.',
      );
    }
    if (p.smtpHost.trim().isNotEmpty) {
      if (p.smtpPort <= 0 || p.smtpPort > 65535) {
        throw const AppException.validation(
          code: 'profile_invalid_smtp_port',
          message: 'Mail server port must be between 1 and 65535.',
        );
      }
      if (!RegExp(r'^[A-Za-z0-9.-]+$').hasMatch(p.smtpHost.trim())) {
        throw const AppException.validation(
          code: 'profile_invalid_smtp_host',
          message: 'Mail server name looks wrong, for example smtp.gmail.com.',
        );
      }
    }
  }

  /// Saves the profile and, when given, moves the invoice counter forward in
  /// the same transaction, so either both change or neither does.
  static Future<ShopProfile> save(
    ShopProfile profile, {
    int? nextInvoiceNumber,
  }) async {
    final cleaned = profile.copyWith(
      shopName: profile.shopName.trim(),
      tagline: profile.tagline.trim(),
      ownerName: profile.ownerName.trim(),
      phone: profile.phone.trim(),
      email: EmailAddress.normalize(profile.email) ?? '',
      address: profile.address.trim(),
      website: profile.website.trim(),
      taxId: profile.taxId.trim(),
      currencyLabel: profile.currencyLabel.trim(),
      invoicePrefix: profile.invoicePrefix.trim().toUpperCase(),
      invoiceTerms: profile.invoiceTerms.trim(),
      invoiceFooter: profile.invoiceFooter.trim(),
      smtpHost: profile.smtpHost.trim().toLowerCase(),
      smtpUsername: profile.smtpUsername.trim(),
      updatedAt: DbShared.nowUtc(),
    );
    validate(cleaned);

    final db = await AppDatabase.db;
    await db.transaction((txn) async {
      await _ensureRowTxn(txn);
      if (nextInvoiceNumber != null) {
        await _setNextInvoiceNumberTxn(txn, nextInvoiceNumber);
      }
      await txn.update(
        'shop_profile',
        cleaned.toEditableMap(),
        where: 'id = 1',
      );
    });
    return fetch();
  }

  /// Lets the owner continue an existing paper series. The number can only
  /// move forward, so an issued number is never handed out twice.
  static Future<void> setNextInvoiceNumber(int value) async {
    final db = await AppDatabase.db;
    await db.transaction((txn) => _setNextInvoiceNumberTxn(txn, value));
  }

  static Future<void> _setNextInvoiceNumberTxn(
    sqflite.DatabaseExecutor txn,
    int value,
  ) async {
    await _ensureRowTxn(txn);
    final current = await fetchTxn(txn);
    if (value == current.nextInvoiceNumber) return;
    if (value < current.nextInvoiceNumber || value > 99999999) {
      throw AppException.validation(
        code: 'profile_invoice_number_backwards',
        message:
            'Next invoice number must be ${current.nextInvoiceNumber} or higher.',
      );
    }
    await txn.update('shop_profile', {
      'next_invoice_number': value,
    }, where: 'id = 1');
  }

  /// Reserves the next invoice number inside the caller's transaction, so a
  /// rolled-back sale also rolls back the number (no gaps, no duplicates).
  static Future<String> allocateInvoiceNumberTxn(
    sqflite.DatabaseExecutor txn,
  ) async {
    await _ensureRowTxn(txn);
    final profile = await fetchTxn(txn);
    var n = profile.nextInvoiceNumber;

    while (true) {
      final candidate = formatInvoiceNumber(profile.invoicePrefix, n);
      final taken = await txn.query(
        'invoices',
        columns: ['id'],
        where: 'invoice_number = ?',
        whereArgs: [candidate],
        limit: 1,
      );
      n++;
      if (taken.isEmpty) {
        await txn.update('shop_profile', {
          'next_invoice_number': n,
        }, where: 'id = 1');
        return candidate;
      }
    }
  }

  static String formatInvoiceNumber(String prefix, int n) {
    final p = prefix.trim().isEmpty ? 'INV' : prefix.trim();
    return '$p-${n.toString().padLeft(5, '0')}';
  }
}
