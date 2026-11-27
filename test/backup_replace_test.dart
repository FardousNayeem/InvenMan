import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:invenman/app/core/domain_constants.dart';
import 'package:invenman/models/backup_models.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/services/backup/auto_backup_service.dart';
import 'package:invenman/services/backup/backup_asset_cleanup.dart';
import 'package:invenman/services/backup/backup_importer.dart';
import 'package:invenman/services/database/app_database.dart';
import 'package:invenman/services/inventory/inventory_service.dart';
import 'package:invenman/services/invoice/shop_profile_service.dart';
import 'package:invenman/services/sales/sales_service.dart';
import 'package:invenman/services/secure/secret_store.dart';

Item _item(String name, {List<String> imagePaths = const []}) {
  final now = DateTime.now().toUtc();
  return Item(
    name: name,
    description: '',
    category: 'phone',
    costPrice: 700,
    sellingPrice: 1000,
    quantity: 10,
    supplier: '',
    imagePaths: imagePaths,
    createdAt: now,
    updatedAt: now,
  );
}

Future<void> _seed({
  required String itemName,
  required String shopName,
  required int nextInvoice,
  bool withInstallment = false,
}) async {
  await InventoryService.insertItem(_item(itemName));
  final item = (await InventoryService.fetchItems()).single;
  await SalesService.sellItem(
    item: item,
    quantitySold: 1,
    sellPricePerUnit: 1000,
    paymentType: PaymentTypes.direct,
  );
  if (withInstallment) {
    await SalesService.sellItem(
      item: (await InventoryService.fetchItems()).single,
      quantitySold: 1,
      sellPricePerUnit: 1000,
      paymentType: PaymentTypes.installment,
      installmentMonths: 3,
      downPayment: 100,
    );
  }
  final profile = await ShopProfileService.fetch();
  await ShopProfileService.save(profile.copyWith(shopName: shopName));
  await ShopProfileService.setNextInvoiceNumber(nextInvoice);
}

Future<int> _count(DatabaseExecutor db, String table) async {
  final rows = await db.rawQuery('SELECT COUNT(*) AS n FROM $table');
  return rows.first['n'] as int;
}

void main() {
  group('auto backup files', () {
    test('names carry the local date and minute', () {
      final at = DateTime(2026, 3, 4, 5, 6);
      expect(
        AutoBackupService.fileNameFor(AutoBackupKind.daily, at),
        'invenman_auto_20260304_0506.inv',
      );
      expect(
        AutoBackupService.fileNameFor(AutoBackupKind.beforeRestore, at),
        'invenman_before_restore_20260304_0506.inv',
      );
      expect(
        AutoBackupService.fileNameFor(AutoBackupKind.daily, at, 2),
        'invenman_auto_20260304_0506_2.inv',
      );
    });

    test('retention keeps the newest 7 daily files and nothing else', () {
      final daily = [
        for (var day = 1; day <= 10; day++)
          '/b/invenman_auto_202611${day.toString().padLeft(2, '0')}_0900.inv',
      ];
      final others = [
        '/b/invenman_before_restore_20260101_0000.inv',
        '/b/invenman_backup_20260101_0000.inv',
        '/b/notes.txt',
        '/b/invenman_auto_20260101_0000.inv.part',
      ];
      final doomed = AutoBackupService.selectForDeletion([
        ...daily.reversed,
        ...others,
      ], AutoBackupKind.daily);
      expect(doomed.toSet(), daily.take(3).toSet());
    });

    test('same-minute copies sort by their counter', () {
      final paths = [
        for (var i = 1; i <= 5; i++)
          '/b/invenman_before_restore_20261110_0930${i == 1 ? '' : '_$i'}.inv',
        '/b/invenman_auto_20200101_0000.inv',
      ];
      final doomed = AutoBackupService.selectForDeletion(
        paths,
        AutoBackupKind.beforeRestore,
      );
      expect(doomed.toSet(), {paths[0], paths[1]});
    });
  });

  group('runIfDue skips without touching storage', () {
    setUp(AppDatabase.useInMemoryDatabaseForTesting);
    tearDown(AppDatabase.close);

    test('when turned off', () async {
      SharedPreferences.setMockInitialValues({
        AutoBackupService.enabledKey: false,
      });
      await InventoryService.insertItem(_item('Phone'));
      expect(await AutoBackupService.instance.runIfDue(), isNull);
    });

    test('when the last run is recent', () async {
      SharedPreferences.setMockInitialValues({
        AutoBackupService.lastRunKey: DateTime.now()
            .subtract(const Duration(hours: 2))
            .toUtc()
            .toIso8601String(),
      });
      await InventoryService.insertItem(_item('Phone'));
      expect(await AutoBackupService.instance.runIfDue(), isNull);
    });

    test('when the database is empty', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await AutoBackupService.instance.runIfDue(), isNull);
    });
  });

  group('orphan images', () {
    late Directory root;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('inv_orphans');
      await AppDatabase.useInMemoryDatabaseForTesting();
    });
    tearDown(() async {
      await AppDatabase.close();
      await root.delete(recursive: true);
    });

    test('selection keeps referenced paths', () {
      final orphans = BackupAssetCleanup.selectOrphans(
        listed: ['/a/keep.jpg', '/a/drop.jpg', '/a/../a/kept2.jpg'],
        referenced: {'/a/keep.jpg', '/a/kept2.jpg'},
      );
      expect(orphans, ['/a/drop.jpg']);
    });

    test('only unreferenced files in the image folders are deleted', () async {
      final products = Directory(p.join(root.path, 'product_images'))
        ..createSync();
      final branding = Directory(p.join(root.path, 'branding_images'))
        ..createSync();
      final missing = Directory(p.join(root.path, 'installment_images'));
      final outside = File(p.join(root.path, 'outside.jpg'))
        ..writeAsStringSync('x');

      final used = File(p.join(products.path, 'used.jpg'))
        ..writeAsStringSync('x');
      final stale = File(p.join(products.path, 'stale.jpg'))
        ..writeAsStringSync('x');
      final logo = File(p.join(branding.path, 'logo.jpg'))
        ..writeAsStringSync('x');
      final oldLogo = File(p.join(branding.path, 'old_logo.jpg'))
        ..writeAsStringSync('x');

      await InventoryService.insertItem(
        _item('Phone', imagePaths: [used.path]),
      );
      final db = await AppDatabase.db;
      await db.insert('shop_profile', {
        'id': 1,
        'logo_path': logo.path,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });

      final listed = await BackupAssetCleanup.listFiles([
        products,
        branding,
        missing,
      ]);
      expect(listed.length, 4);

      final deleted = await BackupAssetCleanup.deleteOrphans(db, [
        products,
        branding,
        missing,
      ]);
      expect(deleted, 2);
      expect(used.existsSync(), isTrue);
      expect(logo.existsSync(), isTrue);
      expect(outside.existsSync(), isTrue);
      expect(stale.existsSync(), isFalse);
      expect(oldLogo.existsSync(), isFalse);
    });
  });

  group('restore transaction', () {
    late Directory root;
    late Database source;
    late List<String> sourceInvoiceNumbers;
    late int sourceSales;
    late int sourcePayments;
    late int sourceHistory;

    setUp(() async {
      SecretStore.instance = MemorySecretStore();
      root = await Directory.systemTemp.createTemp('inv_restore');

      await AppDatabase.useInMemoryDatabaseForTesting();
      await _seed(
        itemName: 'Source phone',
        shopName: 'Source shop',
        nextInvoice: 42,
        withInstallment: true,
      );
      final sourcePath = p.join(root.path, 'source.sqlite');
      await (await AppDatabase.db).execute("VACUUM INTO '$sourcePath'");

      await AppDatabase.useInMemoryDatabaseForTesting();
      await _seed(
        itemName: 'Local item',
        shopName: 'Local shop',
        nextInvoice: 7,
      );
      final local = await AppDatabase.db;
      final invoiceId =
          (await local.query('invoices', limit: 1)).first['id'] as int;
      final now = DateTime.now().toUtc().toIso8601String();
      await local.insert('invoice_deliveries', {
        'invoice_id': invoiceId,
        'recipient': 'a@b.example',
        'role': 'buyer',
        'created_at': now,
        'updated_at': now,
      });

      source = await databaseFactoryFfi.openDatabase(sourcePath);
      sourceInvoiceNumbers = [
        for (final row in await source.query('invoices', orderBy: 'id'))
          row['invoice_number'] as String,
      ];
      sourceSales = await _count(source, 'sale_records');
      sourcePayments = await _count(source, 'installment_payments');
      sourceHistory = await _count(source, 'history_entries');
    });

    tearDown(() async {
      await source.close();
      await AppDatabase.close();
      await root.delete(recursive: true);
    });

    test('replace swaps every record and adopts the profile', () async {
      final db = await AppDatabase.db;
      await db.transaction(
        (txn) => BackupImporter.copyRecordsTxn(
          txn,
          source,
          pathRemap: const {},
          mode: ImportMode.replace,
        ),
      );

      final items = await db.query('items');
      expect(items.map((r) => r['name']), ['Source phone']);
      expect(items.single['id'], 1, reason: 'sequence was reset');
      expect(await _count(db, 'sale_records'), sourceSales);
      expect(await _count(db, 'installment_plans'), 1);
      expect(await _count(db, 'installment_payments'), sourcePayments);
      expect(await _count(db, 'history_entries'), sourceHistory);
      expect(await _count(db, 'invoice_deliveries'), 0);
      expect([
        for (final row in await db.query('invoices', orderBy: 'id'))
          row['invoice_number'],
      ], sourceInvoiceNumbers);

      final profile = (await db.query('shop_profile')).single;
      expect(profile['shop_name'], 'Source shop');
      expect(profile['next_invoice_number'], 42);
    });

    test('a failure inside the transaction leaves local data', () async {
      final db = await AppDatabase.db;
      await expectLater(
        db.transaction((txn) async {
          await BackupImporter.copyRecordsTxn(
            txn,
            source,
            pathRemap: const {},
            mode: ImportMode.replace,
          );
          throw StateError('disk full');
        }),
        throwsStateError,
      );

      expect((await db.query('items')).map((r) => r['name']), ['Local item']);
      expect(await _count(db, 'invoice_deliveries'), 1);
      final profile = (await db.query('shop_profile')).single;
      expect(profile['shop_name'], 'Local shop');
      expect(profile['next_invoice_number'], 7);
    });

    test('append keeps local records and the local profile', () async {
      final db = await AppDatabase.db;
      await db.transaction(
        (txn) => BackupImporter.copyRecordsTxn(
          txn,
          source,
          pathRemap: const {},
          mode: ImportMode.append,
        ),
      );

      expect((await db.query('items', orderBy: 'id')).map((r) => r['name']), [
        'Local item',
        'Source phone',
      ]);
      final profile = (await db.query('shop_profile')).single;
      expect(profile['shop_name'], 'Local shop');
    });
  });
}
