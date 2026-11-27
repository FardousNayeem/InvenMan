import 'package:flutter/material.dart';

import 'package:invenman/app/core/error_text.dart';
import 'package:invenman/components/common/dialogs/app_form_dialog.dart';
import 'package:invenman/components/common/media/image_gallery.dart';
import 'package:invenman/components/common/media/staged_images.dart';
import 'package:invenman/services/media/image_service.dart';

/// Edits a plan's agreement photos. Pops true once [onSave] succeeded.
class InstallmentDocumentEditorDialog extends StatefulWidget {
  final String title;
  final String subtitle;
  final List<String> initialPaths;
  final Future<void> Function(List<String> imagePaths) onSave;

  const InstallmentDocumentEditorDialog({
    super.key,
    required this.title,
    required this.subtitle,
    required this.initialPaths,
    required this.onSave,
  });

  @override
  State<InstallmentDocumentEditorDialog> createState() =>
      _InstallmentDocumentEditorDialogState();
}

class _InstallmentDocumentEditorDialogState
    extends State<InstallmentDocumentEditorDialog> {
  late final StagedImages _images;

  @override
  void initState() {
    super.initState();
    _images = StagedImages(initialPaths: widget.initialPaths)
      ..addListener(_onImagesChanged);
  }

  @override
  void dispose() {
    _images.removeListener(_onImagesChanged);
    _images.dispose();
    super.dispose();
  }

  void _onImagesChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _pick() async {
    try {
      await _images.pick(
        (current) => ImageService.pickAndProcessInstallmentImages(
          existingPaths: current,
          context: context,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not add photos. ${errorText(e)}')),
      );
    }
  }

  Future<bool> _save() async {
    await widget.onSave(_images.paths);
    _images.markCommitted();
    await _images.purgeRemoved();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return AppFormDialog(
      title: widget.title,
      primaryLabel: 'Save documents',
      onSubmit: _save,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.subtitle,
            style: TextStyle(
              fontSize: 14,
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),
          if (_images.count == 0) ...[
            Text(
              'No photos yet. Tap Add photo to attach the agreement.',
              style: TextStyle(fontSize: 14, color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 10),
          ],
          AppImageStrip(
            paths: _images.paths,
            size: 104,
            wrap: true,
            busy: _images.picking,
            maxCount: _images.maxCount,
            viewerTitle: 'Documents',
            onAdd: _pick,
            onRemove: _images.remove,
          ),
        ],
      ),
    );
  }
}
