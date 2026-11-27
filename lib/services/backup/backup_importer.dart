import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/models/backup_models.dart';
import 'package:invenman/models/history.dart';
import 'package:invenman/models/installment_payment.dart';
import 'package:invenman/models/installment_plan.dart';
import 'package:invenman/models/invoice.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/models/sale_record.dart';
import 'package:invenman/services/database/app_database.dart';
import 'package:invenman/services/database/db_shared.dart';
import 'package:invenman/services/repositories/shop_profile_repository.dart';
import 'package:invenman/services/backup/auto_backup_service.dart';
import 'package:invenman/services/backup/backup_archive.dart';
import 'package:invenman/services/backup/backup_asset_cleanup.dart';

/// Reads an `.inv` package and adds its records to this device, or replaces
/// everything here with them.
class BackupImporter {
  const BackupImporter._();

  static int _importAssetSequence = 0;

  static Map<String, dynamic> _withoutId(Map<String, dynamic> map) {
    final copy = Map<String, dynamic>.from(map);
    copy.remove('id');
    return copy;
  }

  /// The manifest's creation stamp, used to warn before importing the same
  /// backup twice (import appends, so a repeat duplicates every row).
  static Future<String?> readBackupCreatedAt(String sourcePath) async {
    try {
      final archive = ZipDecoder().decodeBytes(
        await File(sourcePath).readAsBytes(),
      );
      final manifestEntry = archive.findFile(
        BackupArchive.backupManifestFileName,
      );
      if (manifestEntry == null) return null;

      final map = jsonDecode(utf8.decode(manifestEntry.content));
      if (map is! Map<String, dynamic>) return null;
      final createdAt = BackupManifest.fromMap(map).createdAt.trim();
      return createdAt.isEmpty ? null : createdAt;
    } catch (_) {
      return null;
    }
  }

  static Future<DatabaseImportSummary> importBackupPackageFromPath(
    String sourcePath, {
    ImportMode mode = ImportMode.append,
  }) async {
    final sourceFile = File(sourcePath);

    if (!await sourceFile.exists()) {
      throw const AppException.notFound(
        code: 'backup_file_not_found',
        message: 'Selected backup file could not be found.',
      );
    }

    final extractDir = await BackupArchive.makeUniqueTempDir('invenman_import');
    Directory? dbTempDir;
    sqflite.Database? importDb;

    try {
      final bytes = await sourceFile.readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);

      await BackupArchive.extractArchiveManually(archive, extractDir.path);

      final manifestFile = File(
        p.join(extractDir.path, BackupArchive.backupManifestFileName),
      );

      if (!await manifestFile.exists()) {
        throw const AppException.backup(
          code: 'invalid_backup_file',
          message: 'Selected file is not a valid InvenMan backup.',
        );
      }

      final manifestMap =
          jsonDecode(await manifestFile.readAsString()) as Map<String, dynamic>;

      final manifest = BackupManifest.fromMap(manifestMap);

      if (manifest.app.trim().toLowerCase() != 'invenman') {
        throw const AppException.backup(
          code: 'invalid_backup_file',
          message: 'Selected file is not a valid InvenMan backup.',
        );
      }

      if (manifest.databaseFile.trim().isEmpty) {
        throw const AppException.backup(
          code: 'backup_database_missing',
          message: 'Backup database is missing.',
        );
      }

      final dbPath = BackupArchive.resolveInside(
        extractDir.path,
        manifest.databaseFile,
      );
      final extractedDbFile = File(dbPath ?? '');

      if (dbPath == null || !await extractedDbFile.exists()) {
        throw const AppException.backup(
          code: 'backup_database_missing',
          message: 'Backup database is missing.',
        );
      }

      // The whole package is checked and the copy upgraded to this schema
      // before anything on the device is touched.
      await _assertImportFileLooksValid(extractedDbFile.path);
      dbTempDir = await BackupArchive.makeUniqueTempDir('invenman_import_db');
      final tempCopy = await extractedDbFile.copy(
        p.join(dbTempDir.path, 'database.sqlite'),
      );
      importDb = await AppDatabase.openDatabaseAtPath(tempCopy.path);

      if (mode == ImportMode.replace) {
        try {
          await AutoBackupService.instance.writeSafetyCopy();
        } catch (_) {
          throw const AppException.backup(
            code: 'safety_backup_failed',
            message:
                'Could not save a safety copy of the data on this device, so nothing was replaced. Check storage space and try again.',
          );
        }
      }

      final pathRemap = await _restoreBackupAssets(
        extractDir: extractDir,
        manifest: manifest,
      );

      final targetDb = await AppDatabase.db;
      final DatabaseImportSummary summary;
      try {
        final source = importDb;
        summary = await targetDb.transaction(
          (txn) =>
              copyRecordsTxn(txn, source, pathRemap: pathRemap, mode: mode),
        );
      } catch (_) {
        await _deleteImportedAssets(pathRemap.values);
        rethrow;
      }

      if (mode == ImportMode.replace) {
        try {
          await BackupAssetCleanup.deleteOrphans(
            targetDb,
            await BackupAssetCleanup.appImageFolders(),
          );
        } catch (_) {
          // The restore is committed; leftover images only cost space.
        }
      }

      return summary;
    } on AppException {
      rethrow;
    } on sqflite.DatabaseException {
      throw const AppException.backup(
        code: 'invalid_backup_file',
        message: 'Selected file is not a valid InvenMan backup.',
      );
    } on ArchiveException {
      throw const AppException.backup(
        code: 'invalid_backup_file',
        message: 'Selected file is not a valid InvenMan backup.',
      );
    } on FormatException {
      throw const AppException.backup(
        code: 'invalid_backup_file',
        message: 'Selected file is not a valid InvenMan backup.',
      );
    } on FileSystemException catch (e) {
      throw AppException.backup(
        code: 'backup_import_filesystem_error',
        message: 'Import failed: ${e.message}',
      );
    } finally {
      try {
        await importDb?.close();
      } catch (_) {}
      try {
        await Future.delayed(const Duration(milliseconds: 120));
        await BackupArchive.deleteDirectoryIfExists(extractDir);
        if (dbTempDir != null) {
          await BackupArchive.deleteDirectoryIfExists(dbTempDir);
        }
      } catch (_) {}
    }
  }

  static Future<Map<String, String>> _restoreBackupAssets({
    required Directory extractDir,
    required BackupManifest manifest,
  }) async {
    final remap = <String, String>{};

    for (final entry in manifest.assets) {
      final assetPath = BackupArchive.resolveInside(
        extractDir.path,
        entry.archivePath,
      );
      if (assetPath == null) continue;

      final extractedFile = File(assetPath);
      if (!await extractedFile.exists()) {
        continue;
      }

      final importedPath = await _copyImportedAssetToAppStorage(
        extractedFile,
        kind: entry.kind,
      );

      remap[entry.originalPath] = importedPath;
    }

    return remap;
  }

  static Future<String> _copyImportedAssetToAppStorage(
    File sourceFile, {
    required String kind,
  }) async {
    final baseDir = await getApplicationSupportDirectory();
    final folderName = switch (kind) {
      'installment' => 'installment_images',
      'branding' => 'branding_images',
      _ => 'product_images',
    };

    final targetDir = Directory(p.join(baseDir.path, 'invenman', folderName));

    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    final ext = p.extension(sourceFile.path).isEmpty
        ? '.jpg'
        : p.extension(sourceFile.path);

    final prefix = switch (kind) {
      'installment' => 'installment',
      'branding' => 'logo',
      _ => 'product',
    };

    _importAssetSequence = (_importAssetSequence + 1) % 100000;
    final targetPath = p.join(
      targetDir.path,
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$_importAssetSequence$ext',
    );

    final copied = await sourceFile.copy(targetPath);
    return copied.path;
  }

  static const replacedTables = [
    'invoice_deliveries',
    'invoices',
    'installment_payments',
    'installment_plans',
    'sale_records',
    'items',
    'history_entries',
    'shop_profile',
  ];

  /// Copies every record from [source] into [txn]. In replace mode the
  /// device's records are deleted first, inside the same transaction, so a
  /// failure leaves the old data as it was.
  ///
  /// Paths not in [pathRemap] are dropped: those files were not restored.
  @visibleForTesting
  static Future<DatabaseImportSummary> copyRecordsTxn(
    sqflite.Transaction txn,
    sqflite.DatabaseExecutor source, {
    required Map<String, String> pathRemap,
    required ImportMode mode,
  }) async {
    if (mode == ImportMode.replace) {
      for (final table in replacedTables) {
        await txn.delete(table);
      }
      await txn.delete(
        'sqlite_sequence',
        where:
            'name IN (${List.filled(replacedTables.length, '?').join(', ')})',
        whereArgs: replacedTables,
      );
    }

    int itemsInserted = 0;
    int salesInserted = 0;
    int plansInserted = 0;
    int paymentsInserted = 0;
    int historyInserted = 0;

    final itemIdMap = <int, int>{};
    final saleIdMap = <int, int>{};
    final planIdMap = <int, int>{};

    final itemRows = await source.query('items', orderBy: 'id ASC');
    final saleRows = await source.query('sale_records', orderBy: 'id ASC');
    final planRows = await source.query('installment_plans', orderBy: 'id ASC');
    final paymentRows = await source.query(
      'installment_payments',
      orderBy: 'id ASC',
    );
    final historyRows = await source.query(
      'history_entries',
      orderBy: 'id ASC',
    );

    for (final row in itemRows) {
      final item = Item.fromMap(row);

      final sanitizedItem = item.copyWith(
        imagePaths: _remapImportedPaths(item.imagePaths, pathRemap),
      );

      final newId = await txn.insert(
        'items',
        _withoutId(sanitizedItem.toMap()),
      );

      if (item.id != null) {
        itemIdMap[item.id!] = newId;
      }

      itemsInserted++;
    }

    for (final row in saleRows) {
      final sale = SaleRecord.fromMap(row);

      final sanitizedSale = sale.copyWith(
        installmentImagePaths: _remapImportedPaths(
          sale.installmentImagePaths,
          pathRemap,
        ),
      );

      // copyWith cannot set null, so the item link is written directly:
      // an id with no imported item must not point at a local item.
      final saleRow = _withoutId(sanitizedSale.toMap())
        ..['item_id'] = sale.itemId == null ? null : itemIdMap[sale.itemId!];

      final newId = await txn.insert('sale_records', saleRow);

      if (sale.id != null) {
        saleIdMap[sale.id!] = newId;
      }

      salesInserted++;
    }

    for (final row in planRows) {
      final plan = InstallmentPlan.fromMap(row);
      final newSaleRecordId = saleIdMap[plan.saleRecordId];

      if (newSaleRecordId == null) {
        continue;
      }

      final sanitizedPlan = plan.copyWith(
        saleRecordId: newSaleRecordId,
        installmentImagePaths: _remapImportedPaths(
          plan.installmentImagePaths,
          pathRemap,
        ),
      );

      final newId = await txn.insert(
        'installment_plans',
        _withoutId(sanitizedPlan.toMap()),
      );

      if (plan.id != null) {
        planIdMap[plan.id!] = newId;
      }

      plansInserted++;
    }

    for (final row in paymentRows) {
      final payment = InstallmentPayment.fromMap(row);
      final newPlanId = planIdMap[payment.installmentPlanId];

      if (newPlanId == null) {
        continue;
      }

      final sanitizedPayment = payment.copyWith(installmentPlanId: newPlanId);

      await txn.insert(
        'installment_payments',
        _withoutId(sanitizedPayment.toMap()),
      );

      paymentsInserted++;
    }

    for (final row in historyRows) {
      final history = HistoryEntry.fromMap(row);

      await txn.insert('history_entries', _withoutId(history.toMap()));

      historyInserted++;
    }

    await _importProfileAndInvoicesTxn(
      txn,
      source,
      saleIdMap: saleIdMap,
      pathRemap: pathRemap,
      mode: mode,
    );

    return DatabaseImportSummary(
      itemsInserted: itemsInserted,
      salesInserted: salesInserted,
      installmentPlansInserted: plansInserted,
      installmentPaymentsInserted: paymentsInserted,
      historyInserted: historyInserted,
    );
  }

  /// When appending, the backup's shop profile is adopted only when this
  /// device has none, so importing a colleague's backup never overwrites your
  /// letterhead. Replace adopts it whole, invoice counter included. Invoices
  /// keep their numbers; a number already used here is skipped.
  static Future<void> _importProfileAndInvoicesTxn(
    sqflite.Transaction txn,
    sqflite.DatabaseExecutor importDb, {
    required Map<int, int> saleIdMap,
    required Map<String, String> pathRemap,
    required ImportMode mode,
  }) async {
    if (mode == ImportMode.replace) {
      final rows = await importDb.query(
        'shop_profile',
        where: 'id = 1',
        limit: 1,
      );
      if (rows.isNotEmpty) {
        final row = Map<String, Object?>.from(rows.first);
        final oldLogo = row['logo_path'] as String?;
        row['logo_path'] = oldLogo == null ? null : pathRemap[oldLogo];
        await txn.insert('shop_profile', row);
      }
    }

    final local = await ShopProfileRepository.fetchTxn(txn);
    final imported = await ShopProfileRepository.fetchTxn(importDb);

    if (mode == ImportMode.append &&
        !local.hasShopName &&
        imported.hasShopName) {
      final logo = imported.logoPath == null
          ? null
          : pathRemap[imported.logoPath];
      await txn.insert('shop_profile', {
        'id': 1,
        'updated_at': DbShared.nowUtc().toIso8601String(),
      }, conflictAlgorithm: sqflite.ConflictAlgorithm.ignore);
      await txn.update('shop_profile', {
        ...imported
            .copyWith(logoPath: logo, clearLogo: logo == null)
            .toEditableMap(),
        'next_invoice_number':
            imported.nextInvoiceNumber > local.nextInvoiceNumber
            ? imported.nextInvoiceNumber
            : local.nextInvoiceNumber,
      }, where: 'id = 1');
    }

    final invoiceRows = await importDb.query('invoices', orderBy: 'id ASC');
    for (final row in invoiceRows) {
      final number = row['invoice_number'] as String;
      final taken = await txn.query(
        'invoices',
        columns: ['id'],
        where: 'invoice_number = ?',
        whereArgs: [number],
        limit: 1,
      );
      if (taken.isNotEmpty) continue;

      final oldSaleId = row['sale_record_id'] as int?;
      final snapshot = InvoiceSnapshot.fromJson(row['snapshot_json'] as String);
      final oldLogo = snapshot.logoPath;
      final remappedSnapshot = InvoiceSnapshot.fromMap({
        ...snapshot.toMap(),
        'logoPath': oldLogo == null ? null : pathRemap[oldLogo],
      });

      await txn.insert('invoices', {
        'invoice_number': number,
        'sale_record_id': oldSaleId == null ? null : saleIdMap[oldSaleId],
        'issued_at': row['issued_at'],
        'snapshot_json': remappedSnapshot.toJson(),
        'status': row['status'],
        'created_at': row['created_at'],
        'updated_at': row['updated_at'],
      });
    }
  }

  static List<String> _remapImportedPaths(
    List<String> originalPaths,
    Map<String, String> pathRemap,
  ) {
    final cleaned = <String>[];
    final seen = <String>{};

    for (final original in originalPaths) {
      final mapped = pathRemap[original];

      if (mapped == null || mapped.trim().isEmpty) continue;
      if (seen.contains(mapped)) continue;

      cleaned.add(mapped);
      seen.add(mapped);
    }

    return cleaned;
  }

  static Future<void> _assertImportFileLooksValid(String sourcePath) async {
    sqflite.Database? validationDb;

    try {
      validationDb = await AppDatabase.platformDatabaseFactory.openDatabase(
        sourcePath,
        options: sqflite.OpenDatabaseOptions(
          readOnly: true,
          singleInstance: false,
        ),
      );

      final tables = await validationDb.rawQuery('''
        SELECT name
        FROM sqlite_master
        WHERE type = 'table'
      ''');

      final tableNames = tables
          .map((row) => row['name'] as String? ?? '')
          .where((name) => name.isNotEmpty)
          .toSet();

      const requiredTables = {
        'items',
        'sale_records',
        'installment_plans',
        'installment_payments',
        'history_entries',
      };

      if (!tableNames.containsAll(requiredTables)) {
        throw const AppException.backup(
          code: 'invalid_backup_file',
          message: 'Selected file is not a valid InvenMan backup.',
        );
      }
    } finally {
      await validationDb?.close();
    }
  }

  static Future<void> _deleteImportedAssets(Iterable<String> paths) async {
    for (final path in paths) {
      final trimmed = path.trim();
      if (trimmed.isEmpty) continue;

      try {
        final file = File(trimmed);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {}
    }
  }
}
