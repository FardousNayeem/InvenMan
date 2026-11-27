import 'package:flutter/material.dart';

import 'package:invenman/theme/app_ui.dart';

/// Day header in the history list: a small caps label followed by a
/// hairline, so the group reads as a section and not as another box.
class HistoryGroupHeader extends StatelessWidget {
  final String title;

  const HistoryGroupHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.sm, bottom: AppSpace.xs),
      child: Row(
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.8,
              color: cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(child: Divider(height: 1, color: cs.outlineVariant)),
        ],
      ),
    );
  }
}
