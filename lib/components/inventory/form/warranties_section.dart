import 'package:flutter/material.dart';

import 'package:invenman/components/common/app_text_field.dart';
import 'package:invenman/controllers/item_form_controller.dart';

class ItemWarrantiesSection extends StatelessWidget {
  final ItemFormController controller;

  const ItemWarrantiesSection({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final drafts = controller.warranties;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('Warranties', style: itemFormSectionTitleStyle),
            const Spacer(),
            TextButton.icon(
              onPressed: controller.canAddWarranty
                  ? controller.addWarranty
                  : null,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add'),
            ),
          ],
        ),
        if (drafts.isEmpty)
          Text(
            'No warranty added.',
            style: TextStyle(color: cs.onSurfaceVariant),
          ),
        for (final draft in drafts)
          Padding(
            key: ObjectKey(draft),
            padding: const EdgeInsets.only(top: 10),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: AppTextField(
                    controller: draft.name,
                    label: 'Warranty name',
                    hint: 'Compressor',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppTextField(
                    controller: draft.months,
                    label: 'Months',
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Remove warranty',
                  onPressed: () => controller.removeWarranty(draft),
                  icon: const Icon(Icons.remove_rounded),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

const itemFormSectionTitleStyle = TextStyle(
  fontSize: 18,
  fontWeight: FontWeight.w700,
  letterSpacing: -0.2,
);
