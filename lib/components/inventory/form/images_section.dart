import 'package:flutter/material.dart';

import 'package:invenman/components/common/media/image_gallery.dart';
import 'package:invenman/components/inventory/form/warranties_section.dart';
import 'package:invenman/controllers/item_form_controller.dart';

class ItemImagesSection extends StatelessWidget {
  final ItemFormController controller;
  final VoidCallback onAdd;

  const ItemImagesSection({
    super.key,
    required this.controller,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final images = controller.images;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Images', style: itemFormSectionTitleStyle),
        const SizedBox(height: 10),
        AppImageStrip(
          paths: images.paths,
          wrap: true,
          onAdd: onAdd,
          onRemove: controller.removeImage,
          busy: images.picking,
          maxCount: images.maxCount,
          addLabel: 'Add photos',
          viewerTitle: 'Item photos',
        ),
      ],
    );
  }
}
