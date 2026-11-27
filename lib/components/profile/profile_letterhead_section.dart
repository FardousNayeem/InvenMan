import 'package:flutter/material.dart';

import 'package:invenman/components/profile/accent_swatches.dart';
import 'package:invenman/components/profile/letterhead_preview.dart';
import 'package:invenman/components/profile/logo_field.dart';
import 'package:invenman/components/profile/profile_form_bits.dart';
import 'package:invenman/controllers/shop_profile_controller.dart';
import 'package:invenman/models/shop_profile.dart';
import 'package:invenman/theme/app_ui.dart';

class ProfileLetterheadSection extends StatelessWidget {
  final ShopProfileController controller;

  /// Picking needs a BuildContext for the image source sheet, so the screen
  /// runs it and hands the file to the controller.
  final VoidCallback onPickLogo;

  const ProfileLetterheadSection({
    super.key,
    required this.controller,
    required this.onPickLogo,
  });

  @override
  Widget build(BuildContext context) {
    final c = controller;

    return AppSectionCard(
      title: 'Letterhead',
      subtitle: 'How the top of the invoice looks.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LogoField(
            path: c.logoPath,
            busy: c.pickingLogo,
            onPick: onPickLogo,
            onRemove: c.removeLogo,
          ),
          const SizedBox(height: 18),
          const ProfileFieldLabel('Accent colour'),
          AccentSwatchPicker(selected: c.accent, onChanged: c.setAccent),
          const SizedBox(height: 18),
          const ProfileFieldLabel('Layout'),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: LetterheadLayouts.left,
                label: Text('Logo left'),
              ),
              ButtonSegment(
                value: LetterheadLayouts.center,
                label: Text('Centred'),
              ),
            ],
            selected: {c.layout},
            onSelectionChanged: (s) => c.setLayout(s.first),
          ),
          const SizedBox(height: 18),
          const ProfileFieldLabel('Default paper'),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: PaperFormats.a4, label: Text('A4')),
              ButtonSegment(
                value: PaperFormats.receipt80,
                label: Text('Receipt 80mm'),
              ),
            ],
            selected: {c.paper},
            onSelectionChanged: (s) => c.setPaper(s.first),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: () => showLetterheadPreview(context, c.formProfile()),
            icon: const Icon(Icons.visibility_outlined, size: 18),
            label: const Text('Preview letterhead'),
          ),
        ],
      ),
    );
  }
}
