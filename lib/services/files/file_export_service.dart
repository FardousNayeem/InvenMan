import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class FileExportService {
  const FileExportService._();

  /// Shows the system save dialog and writes [bytes]. Returns false when the
  /// user cancels.
  ///
  /// Since file_picker 12 every platform writes [bytes] itself (Android via the
  /// storage framework), so nothing is written here. [allowedExtensions] only
  /// picks the MIME type the dialog offers.
  static Future<bool> saveBytes({
    required String dialogTitle,
    required String fileName,
    required List<String> allowedExtensions,
    required Uint8List bytes,
  }) async {
    final uri = await FilePicker.saveFile(
      dialogTitle: dialogTitle,
      fileName: fileName,
      mimeType: _mimeFor(allowedExtensions),
      bytes: bytes,
    );
    return uri != null;
  }

  static String _mimeFor(List<String> extensions) {
    return switch (extensions.firstOrNull?.toLowerCase()) {
      'pdf' => 'application/pdf',
      'csv' => 'text/csv',
      _ => 'application/octet-stream',
    };
  }

  /// Picks one file and returns a local path to read it from. Android can hand
  /// back a content URI with no path; those bytes are copied to a private temp
  /// file first.
  static Future<String?> pickOneToLocalPath({
    required String dialogTitle,
    required List<String> allowedExtensions,
  }) async {
    final file = await FilePicker.pickFile(
      dialogTitle: dialogTitle,
      type: FileType.custom,
      allowedExtensions: allowedExtensions,
    );
    if (file == null) return null;

    final path = file.path;
    if (path != null && path.trim().isNotEmpty) return path;

    final dir = await getTemporaryDirectory();
    final safeName = file.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final local = File(p.join(dir.path, 'picked_$safeName'));
    await local.writeAsBytes(await file.readAsBytes(), flush: true);
    return local.path;
  }
}
