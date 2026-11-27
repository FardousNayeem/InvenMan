import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

import 'package:invenman/models/installment_plan.dart';
import 'package:invenman/models/invoice.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/models/sale_record.dart';

/// Removes stored images that no record points at any more, after a replace
/// restore swapped every record out.
class BackupAssetCleanup {
  const BackupAssetCleanup._();

  static const imageFolderNames = [
    'product_images',
    'installment_images',
    'branding_images',
  ];

  /// Every image path the database refers to. Invoice snapshots are included
  /// because a reprinted invoice still shows the logo it was issued with.
  static Future<Set<String>> collectReferencedPaths(
    sqflite.DatabaseExecutor db,
  ) async {
    final paths = <String>{};
    void addAll(Iterable<String> values) {
      for (final value in values) {
        final trimmed = value.trim();
        if (trimmed.isNotEmpty) paths.add(p.normalize(trimmed));
      }
    }

    for (final row in await db.query('items')) {
      addAll(Item.fromMap(row).imagePaths);
    }
    for (final row in await db.query('sale_records')) {
      addAll(SaleRecord.fromMap(row).installmentImagePaths);
    }
    for (final row in await db.query('installment_plans')) {
      addAll(InstallmentPlan.fromMap(row).installmentImagePaths);
    }
    for (final row in await db.query('shop_profile', columns: ['logo_path'])) {
      final logo = row['logo_path'] as String?;
      if (logo != null) addAll([logo]);
    }
    for (final row in await db.query('invoices', columns: ['snapshot_json'])) {
      try {
        final logo = InvoiceSnapshot.fromJson(
          row['snapshot_json'] as String,
        ).logoPath;
        if (logo != null) addAll([logo]);
      } catch (_) {
        // An unreadable snapshot keeps no file alive; it cannot show one.
      }
    }
    return paths;
  }

  /// Files from [listed] that are not in [referenced].
  static List<String> selectOrphans({
    required Iterable<String> listed,
    required Set<String> referenced,
  }) {
    final normalized = referenced.map(p.normalize).toSet();
    return [
      for (final path in listed)
        if (!normalized.contains(p.normalize(path))) path,
    ];
  }

  /// Plain files directly inside each folder; missing folders list nothing.
  static Future<List<String>> listFiles(Iterable<Directory> folders) async {
    final files = <String>[];
    for (final folder in folders) {
      if (!await folder.exists()) continue;
      await for (final entity in folder.list(followLinks: false)) {
        if (entity is File) files.add(entity.path);
      }
    }
    return files;
  }

  static Future<List<Directory>> appImageFolders() async {
    final base = await getApplicationSupportDirectory();
    return [
      for (final name in imageFolderNames)
        Directory(p.join(base.path, 'invenman', name)),
    ];
  }

  /// Deletes unreferenced files in [folders]. Returns how many were removed.
  /// A file that cannot be deleted is left; it only costs space.
  static Future<int> deleteOrphans(
    sqflite.DatabaseExecutor db,
    List<Directory> folders,
  ) async {
    final referenced = await collectReferencedPaths(db);
    final orphans = selectOrphans(
      listed: await listFiles(folders),
      referenced: referenced,
    );
    var deleted = 0;
    for (final path in orphans) {
      try {
        await File(path).delete();
        deleted++;
      } catch (_) {}
    }
    return deleted;
  }
}
