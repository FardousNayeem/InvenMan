import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/app/providers/data_changes.dart';
import 'package:invenman/app/providers/shop_profile_provider.dart';
import 'package:invenman/models/backup_models.dart';
import 'package:invenman/services/backup/auto_backup_service.dart';
import 'package:invenman/services/backup/backup_app_service.dart';
import 'package:invenman/services/export/csv_export_service.dart';
import 'package:invenman/services/files/file_export_service.dart';

/// A backup file chosen for import, checked against earlier imports.
class BackupCandidate {
  final String path;
  final String? createdAt;
  final bool seenBefore;

  const BackupCandidate({
    required this.path,
    required this.createdAt,
    required this.seenBefore,
  });
}

/// Backup, import, delete all and spreadsheet export for the settings
/// screen. Actions throw; the screen turns the error into a message.
class SettingsController extends ChangeNotifier {
  static const importedBackupsKey = 'importedBackupStamps';
  static const deleteConfirmWord = 'DELETE';

  bool _busy = false;
  bool _disposed = false;
  AutoBackupStatus? _autoBackup;

  bool get busy => _busy;

  /// Null until [loadAutoBackup] finished.
  AutoBackupStatus? get autoBackup => _autoBackup;

  Future<void> loadAutoBackup() async {
    _autoBackup = await AutoBackupService.instance.status();
    _notify();
  }

  Future<void> setAutoBackupEnabled(bool enabled) async {
    await AutoBackupService.instance.setEnabled(enabled);
    await loadAutoBackup();
    if (enabled) {
      // Turning it on should not wait for the next app start.
      unawaited(
        AutoBackupService.instance
            .runIfDue()
            .then((result) async {
              if (result != null && !_disposed) await loadAutoBackup();
            })
            .catchError((_) {}),
      );
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Runs one action at a time. Returns null when another is still running.
  Future<T?> _run<T>(Future<T> Function() action) async {
    if (_busy) return null;
    _busy = true;
    _notify();
    try {
      return await action();
    } finally {
      _busy = false;
      _notify();
    }
  }

  static String _stamp() {
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${now.year}${two(now.month)}${two(now.day)}_${two(now.hour)}${two(now.minute)}';
  }

  /// True when the file was saved, false when the save dialog was cancelled.
  Future<bool> exportBackup() async {
    final saved = await _run(() async {
      final bytes = await BackupAppService.buildBackupPackageBytes();
      return FileExportService.saveBytes(
        dialogTitle: 'Save backup',
        fileName: 'invenman_backup_${_stamp()}.inv',
        allowedExtensions: const ['inv'],
        bytes: bytes,
      );
    });
    return saved ?? false;
  }

  Future<bool> exportCsv(CsvExportKind kind) async {
    final saved = await _run(() async {
      final bytes = await CsvExportService.build(kind);
      return FileExportService.saveBytes(
        dialogTitle: 'Save spreadsheet',
        fileName: CsvExportService.fileName(kind, DateTime.now()),
        allowedExtensions: const ['csv'],
        bytes: bytes,
      );
    });
    return saved ?? false;
  }

  /// Asks for a backup file. Null when nothing was picked.
  Future<BackupCandidate?> pickBackup() async {
    final path = await FileExportService.pickOneToLocalPath(
      dialogTitle: 'Choose a backup',
      allowedExtensions: const ['inv'],
    );
    if (path == null) return null;

    final createdAt = await BackupAppService.readBackupCreatedAt(path);
    final prefs = await SharedPreferences.getInstance();
    final imported = prefs.getStringList(importedBackupsKey) ?? const [];
    return BackupCandidate(
      path: path,
      createdAt: createdAt,
      seenBefore: createdAt != null && imported.contains(createdAt),
    );
  }

  /// Replace saves a safety copy to the automatic backup folder first and
  /// stops if that copy cannot be written.
  Future<DatabaseImportSummary?> importBackup(
    BackupCandidate candidate, {
    ImportMode mode = ImportMode.append,
  }) {
    return _run(() async {
      try {
        final summary = await BackupAppService.importBackupPackageFromPath(
          candidate.path,
          mode: mode,
        );
        final createdAt = candidate.createdAt;
        final prefs = await SharedPreferences.getInstance();
        // After a replace, only this backup's records are on the device.
        final imported = mode == ImportMode.replace
            ? const <String>[]
            : prefs.getStringList(importedBackupsKey) ?? const <String>[];
        if (createdAt != null && !imported.contains(createdAt)) {
          await prefs.setStringList(importedBackupsKey, [
            ...imported,
            createdAt,
          ]);
        } else if (mode == ImportMode.replace) {
          await prefs.remove(importedBackupsKey);
        }
        return summary;
      } finally {
        // Reload every page even after a failure, in case anything changed.
        DataChanges.instance.notify();
        try {
          await ShopProfileProvider.instance.refresh();
        } catch (_) {
          // The menu header keeps the old name until the next load.
        }
      }
    });
  }

  /// [typed] must be [deleteConfirmWord].
  Future<void> deleteAllData(String typed) async {
    if (typed.trim() != deleteConfirmWord) {
      throw const AppException.validation(
        code: 'delete_all_not_confirmed',
        message: 'Type DELETE to confirm.',
      );
    }
    await _run(() async {
      try {
        await BackupAppService.deleteAllAppData();
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(importedBackupsKey);
      } finally {
        DataChanges.instance.notify();
        try {
          await ShopProfileProvider.instance.refresh();
        } catch (_) {
          // The menu header keeps the old name until the next load; the
          // delete itself already succeeded or reported its own error.
        }
      }
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
