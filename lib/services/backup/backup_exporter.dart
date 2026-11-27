import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;

import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/models/backup_models.dart';
import 'package:invenman/models/installment_plan.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/models/sale_record.dart';
import 'package:invenman/services/database/app_database.dart';
import 'package:invenman/services/database/db_shared.dart';
import 'package:invenman/services/repositories/shop_profile_repository.dart';
import 'package:invenman/services/backup/backup_archive.dart';

/// Builds the `.inv` package: a database snapshot, a manifest and every
/// referenced image.
class BackupExporter {
  const BackupExporter._();

  static Future<File> exportDatabaseToPath(String destinationPath) async {
    final dbClient = await AppDatabase.db;
    final outFile = File(destinationPath);

    if (!await outFile.parent.exists()) {
      await outFile.parent.create(recursive: true);
    }

    if (await outFile.exists()) {
      await outFile.delete();
    }

    final escapedPath = destinationPath.replaceAll("'", "''");

    try {
      await dbClient.execute('PRAGMA wal_checkpoint(FULL)');
      await dbClient.execute("VACUUM INTO '$escapedPath'");
      return outFile;
    } catch (_) {
      final sourcePath = await AppDatabase.getDatabasePath();
      await AppDatabase.close();

      try {
        final sourceFile = File(sourcePath);
        await sourceFile.copy(destinationPath);
      } finally {
        await AppDatabase.db;
      }

      return outFile;
    }
  }

  static Future<List<BackupAssetManifestEntry>>
  _collectBackupAssetEntries() async {
    final dbClient = await AppDatabase.db;

    final usedArchivePaths = <String>{};
    final seenOriginalPaths = <String>{};
    final entries = <BackupAssetManifestEntry>[];

    Future<void> addPaths(List<String> paths) async {
      for (final rawPath in paths) {
        final path = rawPath.trim();

        if (path.isEmpty || seenOriginalPaths.contains(path)) continue;

        final file = File(path);
        if (!await file.exists()) continue;

        seenOriginalPaths.add(path);

        final kind = BackupArchive.inferAssetKindFromPath(path);
        final archivePath = BackupArchive.buildUniqueArchiveAssetPath(
          folderName: BackupArchive.assetFolderNameForKind(kind),
          originalPath: path,
          usedArchivePaths: usedArchivePaths,
        );

        entries.add(
          BackupAssetManifestEntry(
            originalPath: path,
            archivePath: archivePath,
            kind: kind,
          ),
        );
      }
    }

    final itemRows = await dbClient.query('items');
    for (final row in itemRows) {
      final item = Item.fromMap(row);
      await addPaths(item.imagePaths);
    }

    final saleRows = await dbClient.query('sale_records');
    for (final row in saleRows) {
      final sale = SaleRecord.fromMap(row);
      await addPaths(sale.installmentImagePaths);
    }

    final planRows = await dbClient.query('installment_plans');
    for (final row in planRows) {
      final plan = InstallmentPlan.fromMap(row);
      await addPaths(plan.installmentImagePaths);
    }

    final profile = await ShopProfileRepository.fetchTxn(dbClient);
    if (profile.logoPath != null) await addPaths([profile.logoPath!]);

    return entries;
  }

  static Future<File> exportBackupPackageToPath(String destinationPath) async {
    final zipData = await buildBackupPackageBytes();

    final outFile = File(destinationPath);
    if (!await outFile.parent.exists()) {
      await outFile.parent.create(recursive: true);
    }
    await outFile.writeAsBytes(zipData, flush: true);
    return outFile;
  }

  /// The whole `.inv` package in memory. Mobile save dialogs need the bytes
  /// up front because they write through the platform, not a file path.
  static Future<Uint8List> buildBackupPackageBytes() async {
    final workDir = await BackupArchive.makeUniqueTempDir('invenman_export');

    try {
      final dbSnapshotPath = p.join(
        workDir.path,
        BackupArchive.backupDatabaseFileName,
      );
      await exportDatabaseToPath(dbSnapshotPath);

      final assetEntries = await _collectBackupAssetEntries();

      final manifest = BackupManifest(
        app: 'InvenMan',
        backupVersion: BackupArchive.backupFormatVersion,
        createdAt: DbShared.nowUtc().toIso8601String(),
        databaseFile: BackupArchive.backupDatabaseFileName,
        dbSchemaVersion: AppDatabase.databaseVersion,
        assets: assetEntries,
      );

      final manifestFile = File(
        p.join(workDir.path, BackupArchive.backupManifestFileName),
      );

      await manifestFile.writeAsString(
        jsonEncode(manifest.toMap()),
        flush: true,
      );

      final archive = Archive();

      final dbFile = File(dbSnapshotPath);
      archive.addFile(
        ArchiveFile(
          BackupArchive.backupDatabaseFileName,
          await dbFile.length(),
          await dbFile.readAsBytes(),
        ),
      );

      archive.addFile(
        ArchiveFile(
          BackupArchive.backupManifestFileName,
          await manifestFile.length(),
          await manifestFile.readAsBytes(),
        ),
      );

      for (final entry in assetEntries) {
        final file = File(entry.originalPath);

        if (!await file.exists()) continue;

        archive.addFile(
          ArchiveFile(
            entry.archivePath,
            await file.length(),
            await file.readAsBytes(),
          ),
        );
      }

      final zipData = ZipEncoder().encode(archive);

      if (zipData.isEmpty) {
        throw const AppException.backup(
          code: 'backup_package_empty',
          message: 'Backup package is empty.',
        );
      }

      return Uint8List.fromList(zipData);
    } finally {
      try {
        await BackupArchive.deleteDirectoryIfExists(workDir);
      } catch (_) {}
    }
  }
}
