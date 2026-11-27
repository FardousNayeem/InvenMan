import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:invenman/models/backup_models.dart';
import 'package:invenman/services/backup/backup_exporter.dart';
import 'package:invenman/services/backup/backup_importer.dart';
import 'package:invenman/services/database/app_database.dart';
import 'package:invenman/services/secure/secret_store.dart';

/// Entry point for backup, restore and wipe. The work lives in
/// [BackupExporter], [BackupImporter] and BackupArchive.
class BackupService {
  const BackupService._();

  static Future<File> exportDatabaseToPath(String destinationPath) =>
      BackupExporter.exportDatabaseToPath(destinationPath);

  static Future<File> exportBackupPackageToPath(String destinationPath) =>
      BackupExporter.exportBackupPackageToPath(destinationPath);

  static Future<Uint8List> buildBackupPackageBytes() =>
      BackupExporter.buildBackupPackageBytes();

  static Future<String?> readBackupCreatedAt(String sourcePath) =>
      BackupImporter.readBackupCreatedAt(sourcePath);

  static Future<DatabaseImportSummary> importBackupPackageFromPath(
    String sourcePath, {
    ImportMode mode = ImportMode.append,
  }) => BackupImporter.importBackupPackageFromPath(sourcePath, mode: mode);

  static Future<void> deleteAllAppData() async {
    await SecretStore.instance.write(SecretStore.smtpPasswordKey, null);
    await AppDatabase.close();

    final supportDir = await getApplicationSupportDirectory();
    final rootDir = Directory(p.join(supportDir.path, 'invenman'));

    if (await rootDir.exists()) {
      await rootDir.delete(recursive: true);
    }

    await AppDatabase.db;
  }
}
