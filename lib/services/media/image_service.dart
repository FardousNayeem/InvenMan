import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/theme/app_ui.dart';

enum AppImageType { product, installment, branding }

class ImageService {
  static const int maxImagesPerSet = 5;
  static const int _maxDimension = 1600;
  static const int _jpgQuality = 88;
  static int _fileSequence = 0;

  static Future<List<String>> pickAndProcessImages({
    required List<String> existingPaths,
    BuildContext? context,
    AppImageType type = AppImageType.product,
  }) async {
    final existing = List<String>.from(existingPaths);

    if (existing.length >= maxImagesPerSet) {
      throw const AppException.validation(
        code: 'image_limit_reached',
        message: 'Maximum 5 images allowed.',
      );
    }

    final remaining = maxImagesPerSet - existing.length;
    final files = await _pickSourceFiles(
      context: context,
      remaining: remaining,
      type: type,
    );

    if (files.isEmpty) return existing;

    final processed = <String>[...existing];

    for (final file in files) {
      final savedPath = await _processAndSaveImage(file, type: type);
      processed.add(savedPath);
    }

    return processed.take(maxImagesPerSet).toList();
  }

  static Future<List<String>> pickAndProcessProductImages({
    required List<String> existingPaths,
    BuildContext? context,
  }) {
    return pickAndProcessImages(
      existingPaths: existingPaths,
      context: context,
      type: AppImageType.product,
    );
  }

  static Future<List<String>> pickAndProcessInstallmentImages({
    required List<String> existingPaths,
    required BuildContext context,
  }) {
    return pickAndProcessImages(
      existingPaths: existingPaths,
      context: context,
      type: AppImageType.installment,
    );
  }

  /// Picks one logo and stores it as PNG (keeps transparency), at most
  /// 600 px on the long side. Returns null when the user cancels.
  static Future<String?> pickAndProcessLogo({BuildContext? context}) async {
    final files = await _pickSourceFiles(
      context: context,
      remaining: 1,
      type: AppImageType.product,
    );
    if (files.isEmpty) return null;

    final bytes = await files.first.readAsBytes();
    final encoded = await compute(_resizeAndEncodePng, bytes);
    if (encoded == null) {
      throw const AppException.validation(
        code: 'image_decode_failed',
        message: 'Could not read selected image.',
      );
    }

    final dir = await _getImageDirectory(AppImageType.branding);
    final path = p.join(
      dir.path,
      _buildFileName(AppImageType.branding).replaceAll('.jpg', '.png'),
    );
    await File(path).writeAsBytes(encoded, flush: true);
    return path;
  }

  static Future<void> deleteImageFile(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }

  static Future<List<XFile>> _pickSourceFiles({
    required BuildContext? context,
    required int remaining,
    required AppImageType type,
  }) async {
    final isMobile =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);

    if (isMobile) {
      final picker = ImagePicker();

      ImageSource? source;
      if (context != null && type == AppImageType.installment) {
        source = await _showMobileSourceSheet(context);
      } else {
        source = ImageSource.gallery;
      }

      if (source == null) return const [];

      if (source == ImageSource.camera) {
        final photo = await picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 95,
        );
        return photo == null ? const [] : [photo];
      }

      final galleryPhotos = await picker.pickMultiImage(imageQuality: 95);

      if (galleryPhotos.isEmpty) return const [];
      return galleryPhotos.take(remaining).toList();
    }

    if (remaining <= 1) {
      final file = await FilePicker.pickFile(type: FileType.image);
      return file == null ? const [] : [file.xFile];
    }

    final files = await FilePicker.pickFiles(type: FileType.image);
    return files.take(remaining).map((file) => file.xFile).toList();
  }

  static Future<ImageSource?> _showMobileSourceSheet(
    BuildContext context,
  ) async {
    return showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppUi.cardRadius),
        ),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(AppUi.pillRadius),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Add image',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: const Text('Camera'),
                  onTap: () => Navigator.pop(context, ImageSource.camera),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Gallery'),
                  onTap: () => Navigator.pop(context, ImageSource.gallery),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// XFile, not File: pickers can return content URIs without a path.
  static Future<String> _processAndSaveImage(
    XFile inputFile, {
    required AppImageType type,
  }) async {
    final bytes = await inputFile.readAsBytes();

    // Decoding a 12 MP photo takes long enough to freeze the UI, so the
    // decode, resize and encode run on a background isolate.
    final encoded = await compute(_resizeAndEncodeJpg, bytes);

    if (encoded == null) {
      throw const AppException.validation(
        code: 'image_decode_failed',
        message: 'Could not read selected image.',
      );
    }

    final saveDir = await _getImageDirectory(type);
    final outputPath = p.join(saveDir.path, _buildFileName(type));

    await File(outputPath).writeAsBytes(encoded, flush: true);
    return outputPath;
  }

  static Future<Directory> _getImageDirectory(AppImageType type) async {
    final baseDir = await getApplicationSupportDirectory();
    final folderName = switch (type) {
      AppImageType.product => 'product_images',
      AppImageType.installment => 'installment_images',
      AppImageType.branding => 'branding_images',
    };

    final dir = Directory(p.join(baseDir.path, 'invenman', folderName));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static String _buildFileName(AppImageType type) {
    final prefix = switch (type) {
      AppImageType.product => 'product',
      AppImageType.installment => 'installment',
      AppImageType.branding => 'logo',
    };
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    _fileSequence = (_fileSequence + 1) % 100000;
    return '${prefix}_${timestamp}_$_fileSequence.jpg';
  }

  static Future<void> deleteImageFiles(Iterable<String> paths) async {
    for (final path in paths) {
      await deleteImageFile(path);
    }
  }

  static Future<Directory> getAppRootDirectory() async {
    final baseDir = await getApplicationSupportDirectory();
    final dir = Directory(p.join(baseDir.path, 'invenman'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static Future<Directory> getImageDirectory(AppImageType type) {
    return _getImageDirectory(type);
  }

  static Future<String> importBackupImage({
    required File sourceFile,
    required AppImageType type,
  }) async {
    final targetDir = await _getImageDirectory(type);
    final targetPath = p.join(targetDir.path, _buildFileName(type));
    final copied = await sourceFile.copy(targetPath);
    return copied.path;
  }
}

Uint8List? _resizeAndEncodeJpg(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;

  // Camera JPEGs often store rotation in EXIF; bake it in before EXIF is lost.
  final oriented = img.bakeOrientation(decoded);
  const maxDimension = ImageService._maxDimension;

  final resized =
      oriented.width <= maxDimension && oriented.height <= maxDimension
      ? oriented
      : oriented.width >= oriented.height
      ? img.copyResize(oriented, width: maxDimension)
      : img.copyResize(oriented, height: maxDimension);

  return Uint8List.fromList(
    img.encodeJpg(resized, quality: ImageService._jpgQuality),
  );
}

Uint8List? _resizeAndEncodePng(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;

  final oriented = img.bakeOrientation(decoded);
  const maxDimension = 600;
  final resized =
      oriented.width <= maxDimension && oriented.height <= maxDimension
      ? oriented
      : oriented.width >= oriented.height
      ? img.copyResize(oriented, width: maxDimension)
      : img.copyResize(oriented, height: maxDimension);

  return Uint8List.fromList(img.encodePng(resized));
}
