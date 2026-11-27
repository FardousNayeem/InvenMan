import 'dart:io';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:invenman/app/core/app_exception.dart';

/// Archive layout and safe extraction shared by export and import.
class BackupArchive {
  const BackupArchive._();

  static const String backupManifestFileName = 'manifest.json';

  static const String backupDatabaseFileName = 'database.sqlite';

  static const int backupFormatVersion = 1;

  static const int maxExtractedBytes = 2 * 1024 * 1024 * 1024;

  static Future<void> deleteDirectoryIfExists(Directory dir) async {
    if (!await dir.exists()) return;

    for (var attempt = 0; attempt < 6; attempt++) {
      try {
        if (await dir.exists()) {
          await dir.delete(recursive: true);
        }
        return;
      } on FileSystemException {
        if (attempt == 5) rethrow;
        await Future.delayed(Duration(milliseconds: 120 * (attempt + 1)));
      }
    }
  }

  static Future<Directory> makeUniqueTempDir(
    String prefix, {
    bool createNow = true,
  }) async {
    final tempDir = await getTemporaryDirectory();

    for (var i = 0; i < 1000; i++) {
      final suffix = '${DateTime.now().microsecondsSinceEpoch}_$i';
      final dir = Directory(p.join(tempDir.path, '${prefix}_$suffix'));

      if (!await dir.exists()) {
        if (createNow) {
          await dir.create(recursive: true);
        }
        return dir;
      }
    }

    throw const AppException.storage(
      code: 'temp_directory_allocation_failed',
      message: 'Could not allocate a temporary working directory.',
    );
  }

  /// Joins a manifest path onto [root], or null when it would escape [root].
  static String? resolveInside(String root, String relative) {
    final cleaned = relative.replaceAll('\\', '/').trim();
    if (cleaned.isEmpty || p.isAbsolute(cleaned)) return null;

    final resolved = p.normalize(p.join(root, cleaned));
    return p.isWithin(p.normalize(root), resolved) ? resolved : null;
  }

  static Future<void> extractArchiveManually(
    Archive archive,
    String outputPath,
  ) async {
    final root = Directory(outputPath);

    if (!await root.exists()) {
      await root.create(recursive: true);
    }

    var totalBytes = 0;

    for (final entry in archive) {
      final safeName = entry.name.replaceAll('\\', '/').trim();
      if (safeName.isEmpty) continue;

      final resolved = p.normalize(p.join(outputPath, safeName));
      if (p.isAbsolute(safeName) ||
          safeName.contains(':') ||
          !p.isWithin(p.normalize(outputPath), resolved)) {
        throw const AppException.backup(
          code: 'invalid_backup_file',
          message: 'Selected file is not a valid InvenMan backup.',
        );
      }

      totalBytes += entry.size;
      if (totalBytes > maxExtractedBytes) {
        throw const AppException.backup(
          code: 'backup_too_large',
          message: 'This backup is larger than 2 GB and cannot be imported.',
        );
      }

      final outPath = resolved;

      if (entry.isFile) {
        final outFile = File(outPath);

        if (!await outFile.parent.exists()) {
          await outFile.parent.create(recursive: true);
        }

        final data = entry.content;
        await outFile.writeAsBytes(data, flush: true);
      } else {
        final outDir = Directory(outPath);

        if (!await outDir.exists()) {
          await outDir.create(recursive: true);
        }
      }
    }
  }

  static String inferAssetKindFromPath(String path) {
    final normalized = path.replaceAll('\\', '/').toLowerCase();

    if (normalized.contains('/installment_images/')) {
      return 'installment';
    }
    if (normalized.contains('/branding_images/')) {
      return 'branding';
    }

    return 'product';
  }

  static String assetFolderNameForKind(String kind) {
    return switch (kind) {
      'installment' => 'assets/installment_images',
      'branding' => 'assets/branding_images',
      _ => 'assets/product_images',
    };
  }

  static String buildUniqueArchiveAssetPath({
    required String folderName,
    required String originalPath,
    required Set<String> usedArchivePaths,
  }) {
    final extRaw = p.extension(originalPath);
    final ext = extRaw.isEmpty ? '.jpg' : extRaw;

    final base = p
        .basenameWithoutExtension(originalPath)
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')
        .trim();

    final safeBase = base.isEmpty ? 'asset' : base;

    var candidate = '$folderName/$safeBase$ext';
    var counter = 1;

    while (usedArchivePaths.contains(candidate)) {
      candidate = '$folderName/${safeBase}_$counter$ext';
      counter++;
    }

    usedArchivePaths.add(candidate);
    return candidate;
  }
}
