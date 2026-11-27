/// Photo list for a form that picks images before the record is saved.
/// Newly picked files belong to the form until [StagedImages.markCommitted];
/// until then cancelling (or disposing) deletes them, and only them.
///
/// Typical form: create in initState with the record's current paths, call
/// [StagedImages.pick] from the add button, [StagedImages.markCommitted] right
/// after the database write succeeds, then [StagedImages.purgeRemoved], and
/// [StagedImages.dispose] in dispose.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:invenman/services/media/image_service.dart';

/// Receives the current paths and returns the full new list (current plus
/// picked), as the ImageService.pickAndProcess* functions do.
typedef StagedImagePicker =
    Future<List<String>> Function(List<String> currentPaths);

class StagedImages extends ChangeNotifier {
  final int maxCount;
  final List<String> _initial;
  List<String> _paths;
  final Set<String> _new = {};
  final Set<String> _removedExisting = {};
  bool _picking = false;
  bool _committed = false;
  bool _discarded = false;
  bool _disposed = false;

  StagedImages({
    List<String> initialPaths = const [],
    this.maxCount = ImageService.maxImagesPerSet,
  }) : _initial = List.unmodifiable(initialPaths),
       _paths = List.of(initialPaths);

  List<String> get paths => List.unmodifiable(_paths);
  int get count => _paths.length;
  bool get isFull => _paths.length >= maxCount;
  bool get picking => _picking;
  bool get committed => _committed;

  /// True when the list differs from the initial paths.
  bool get changed => !listEquals(_paths, _initial);

  /// Ignored while a pick is running, when full, or after commit or discard.
  /// Picker errors are rethrown for the caller to show.
  Future<void> pick(StagedImagePicker picker) async {
    if (_picking || _committed || _discarded || isFull) return;
    _picking = true;
    _notify();

    try {
      final before = _paths.toSet();
      final picked = await picker(List.of(_paths));
      final kept = picked.take(maxCount).toList();
      final added = kept.where((p) => !before.contains(p)).toList();
      final overflow = picked
          .skip(maxCount)
          .where((p) => !before.contains(p))
          .toList();
      if (overflow.isNotEmpty) await ImageService.deleteImageFiles(overflow);

      // The form closed or saved while the picker was open, so nothing will
      // ever reference these files.
      if (_discarded || _committed) {
        await ImageService.deleteImageFiles(added);
        return;
      }

      _paths = kept;
      _new.addAll(added);
    } finally {
      _picking = false;
      _notify();
    }
  }

  /// A new file is deleted at once; an existing one only after
  /// [purgeRemoved], because the saved record still points at it.
  Future<void> remove(String path) async {
    if (!_paths.remove(path)) return;
    _notify();
    if (_new.remove(path)) {
      await ImageService.deleteImageFile(path);
    } else if (_initial.contains(path)) {
      _removedExisting.add(path);
    }
  }

  /// Call as soon as the record referencing [paths] is saved. From here on
  /// nothing deletes the newly picked files.
  void markCommitted() {
    _committed = true;
    _new.clear();
  }

  /// Deletes existing files the user removed. Only runs after
  /// [markCommitted]; failures are ignored because a leftover file is
  /// harmless.
  Future<void> purgeRemoved() async {
    if (!_committed) return;
    final doomed = _removedExisting.where((p) => !_paths.contains(p)).toList();
    _removedExisting.clear();
    try {
      await ImageService.deleteImageFiles(doomed);
    } catch (_) {}
  }

  /// Deletes newly picked files unless committed. Existing files are never
  /// touched. Safe to call more than once.
  Future<void> discardUncommitted() async {
    _discarded = true;
    if (_committed || _new.isEmpty) return;
    final doomed = List.of(_new);
    _new.clear();
    _paths.removeWhere(doomed.contains);
    _notify();
    await ImageService.deleteImageFiles(doomed);
  }

  @override
  void dispose() {
    _disposed = true;
    if (!_discarded) unawaited(discardUncommitted());
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }
}
