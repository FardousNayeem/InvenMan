import 'package:flutter/material.dart';

import 'package:invenman/components/common/media/image_gallery.dart';
import 'package:invenman/theme/app_ui.dart';

class LogoField extends StatelessWidget {
  final String? path;
  final bool busy;
  final VoidCallback? onPick;
  final VoidCallback? onRemove;

  const LogoField({
    super.key,
    required this.path,
    required this.busy,
    required this.onPick,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hasLogo = path != null;

    return Row(
      children: [
        Container(
          width: 72,
          height: 72,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: cs.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppUi.innerRadius),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: busy
              ? const Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.4),
                  ),
                )
              : hasLogo
              ? Padding(
                  padding: const EdgeInsets.all(6),
                  child: AppImageThumb(
                    path: path!,
                    fit: BoxFit.contain,
                    cacheWidth: 180,
                    radius: AppUi.pillRadius,
                    semanticLabel: 'Shop logo',
                  ),
                )
              : Icon(
                  Icons.storefront_outlined,
                  size: 28,
                  color: cs.onSurfaceVariant,
                ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OutlinedButton.icon(
                onPressed: busy ? null : onPick,
                icon: const Icon(Icons.image_outlined, size: 18),
                label: Text(hasLogo ? 'Change logo' : 'Add logo'),
              ),
              if (hasLogo)
                TextButton(
                  onPressed: busy ? null : onRemove,
                  child: const Text('Remove logo'),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
