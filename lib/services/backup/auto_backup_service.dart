import 'dart:io';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:invenman/app/core/error_text.dart';
import 'package:invenman/models/backup_models.dart';
import 'package:invenman/services/backup/backup_exporter.dart';
import 'package:invenman/services/database/app_database.dart';

/// Daily backups and the safety copy written before a replace restore. Files
/// go to a folder the shop owner can find in a file manager.
class AutoBackupService {
  AutoBackupService._();

  static final AutoBackupService instance = AutoBackupService._();

  static const enabledKey = 'autoBackupEnabled';
  static const lastRunKey = 'autoBackupLastRunAt';

  static final RegExp _namePattern = RegExp(
    r'^(invenman_(?:auto|before_restore)_)(\d{8}_\d{4})(?:_(\d+))?\.inv$',
  );

  bool _running = false;

  static String stamp(DateTime local) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${local.year}${two(local.month)}${two(local.day)}_'
        '${two(local.hour)}${two(local.minute)}';
  }

  /// `invenman_auto_20261110_0930.inv`; [counter] above 1 is appended so two
  /// backups in the same minute never overwrite each other.
  static String fileNameFor(
    AutoBackupKind kind,
    DateTime local, [
    int counter = 1,
  ]) {
    final suffix = counter > 1 ? '_$counter' : '';
    return '${kind.filePrefix}${stamp(local)}$suffix.inv';
  }

  /// Paths of [kind] files beyond the newest [AutoBackupKind.keep]. Files of
  /// other kinds and manual backups are never returned.
  static List<String> selectForDeletion(
    Iterable<String> paths,
    AutoBackupKind kind,
  ) {
    final matching = <(String, String, int)>[];
    for (final path in paths) {
      final match = _namePattern.firstMatch(p.basename(path));
      if (match == null || match.group(1) != kind.filePrefix) continue;
      matching.add((path, match.group(2)!, int.parse(match.group(3) ?? '1')));
    }
    matching.sort((a, b) {
      final byStamp = b.$2.compareTo(a.$2);
      return byStamp != 0 ? byStamp : b.$3.compareTo(a.$3);
    });
    return [for (final entry in matching.skip(kind.keep)) entry.$1];
  }

  Future<Directory> backupDirectory() async {
    Directory? dir;
    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final external = await getExternalStorageDirectory();
        if (external != null) dir = Directory(p.join(external.path, 'Backups'));
      } else {
        final docs = await getApplicationDocumentsDirectory();
        dir = Directory(p.join(docs.path, 'InvenMan Backups'));
      }
    } catch (_) {
      dir = null;
    }
    // Outside the invenman folder so "Delete all data" keeps these files.
    dir ??= Directory(
      p.join((await getApplicationSupportDirectory()).path, 'Backups'),
    );
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<AutoBackupStatus> status() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(lastRunKey);
    return AutoBackupStatus(
      enabled: prefs.getBool(enabledKey) ?? true,
      lastRunAt: raw == null ? null : DateTime.tryParse(raw)?.toLocal(),
      folderPath: (await backupDirectory()).path,
    );
  }

  Future<void> setEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(enabledKey, enabled);
  }

  /// Null when skipped: turned off, not due yet, nothing to back up, or a
  /// run already in progress. Never throws.
  Future<AutoBackupResult?> runIfDue({
    Duration interval = const Duration(hours: 24),
  }) async {
    if (_running) return null;
    _running = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!(prefs.getBool(enabledKey) ?? true)) return null;

      final now = DateTime.now();
      final raw = prefs.getString(lastRunKey);
      final last = raw == null ? null : DateTime.tryParse(raw);
      // A last run in the future means the clock moved back; run anyway.
      if (last != null &&
          !last.isAfter(now) &&
          now.difference(last) < interval) {
        return null;
      }

      if (!await _hasAnyRecords()) return null;

      final file = await _write(AutoBackupKind.daily);
      await prefs.setString(lastRunKey, now.toUtc().toIso8601String());
      return AutoBackupResult.saved(file.path);
    } catch (e) {
      return AutoBackupResult.failed(errorText(e));
    } finally {
      _running = false;
    }
  }

  /// Throws when the copy could not be written; the restore must then stop.
  Future<File> writeSafetyCopy() => _write(AutoBackupKind.beforeRestore);

  Future<File> _write(AutoBackupKind kind) async {
    final dir = await backupDirectory();
    final now = DateTime.now();

    var counter = 1;
    var target = File(p.join(dir.path, fileNameFor(kind, now)));
    while (await target.exists()) {
      counter++;
      target = File(p.join(dir.path, fileNameFor(kind, now, counter)));
    }

    final bytes = await BackupExporter.buildBackupPackageBytes();
    // Written under a name the retention pattern ignores, then renamed, so a
    // half-written file never counts as one of the kept backups.
    final partial = File('${target.path}.part');
    try {
      await partial.writeAsBytes(bytes, flush: true);
      await partial.rename(target.path);
    } catch (_) {
      try {
        if (await partial.exists()) await partial.delete();
      } catch (_) {}
      rethrow;
    }

    await _prune(dir, kind);
    return target;
  }

  Future<void> _prune(Directory dir, AutoBackupKind kind) async {
    try {
      final paths = <String>[];
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is File) paths.add(entity.path);
      }
      for (final path in selectForDeletion(paths, kind)) {
        try {
          await File(path).delete();
        } catch (_) {}
      }
    } catch (_) {
      // Old copies only cost space; the new backup is already saved.
    }
  }

  Future<bool> _hasAnyRecords() async {
    final db = await AppDatabase.db;
    const tables = [
      'items',
      'sale_records',
      'installment_plans',
      'installment_payments',
      'history_entries',
      'invoices',
    ];
    for (final table in tables) {
      final rows = await db.rawQuery('SELECT 1 FROM $table LIMIT 1');
      if (rows.isNotEmpty) return true;
    }
    final profile = await db.rawQuery(
      "SELECT 1 FROM shop_profile WHERE shop_name != '' LIMIT 1",
    );
    return profile.isNotEmpty;
  }
}
