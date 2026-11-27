import 'package:flutter/material.dart';

import 'package:invenman/components/common/media/image_gallery.dart';
import 'package:invenman/theme/app_ui.dart';

/// Agreement photos. Tapping one opens the shared fullscreen viewer.
class InstallmentDocumentsCard extends StatelessWidget {
  final List<String> imagePaths;
  final VoidCallback onEdit;

  const InstallmentDocumentsCard({
    super.key,
    required this.imagePaths,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: AppSectionCard(
        title: 'Documents',
        subtitle: 'Agreement photos for this plan',
        trailing: FilledButton.tonalIcon(
          onPressed: onEdit,
          icon: const Icon(Icons.edit_rounded),
          label: const Text('Edit documents'),
        ),
        child: SizedBox(
          width: double.infinity,
          child: AppImageStrip(
            paths: imagePaths,
            size: 120,
            wrap: true,
            viewerTitle: 'Documents',
            emptyText:
                'No documents yet. Tap Edit documents to add agreement photos.',
          ),
        ),
      ),
    );
  }
}
