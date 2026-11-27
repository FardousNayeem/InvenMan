import 'package:flutter/material.dart';

import 'package:invenman/components/common/app_text_field.dart';
import 'package:invenman/controllers/item_form_controller.dart';
import 'package:invenman/theme/app_ui.dart';

class ItemColorsSection extends StatefulWidget {
  final ItemFormController controller;

  const ItemColorsSection({super.key, required this.controller});

  @override
  State<ItemColorsSection> createState() => _ItemColorsSectionState();
}

class _ItemColorsSectionState extends State<ItemColorsSection> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _add() {
    if (widget.controller.addColor(_input.text)) {
      setState(_input.clear);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final colors = widget.controller.colors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppUi.innerRadius),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Colors',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  controller: _input,
                  label: 'Add color',
                  hint: 'Black, Silver, Blue...',
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: _input.text.trim().isEmpty ? null : _add,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (colors.isEmpty)
            Text(
              'No colors added.',
              style: TextStyle(color: cs.onSurfaceVariant),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final color in colors)
                  InputChip(
                    label: Text(color),
                    onDeleted: () => widget.controller.removeColor(color),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
