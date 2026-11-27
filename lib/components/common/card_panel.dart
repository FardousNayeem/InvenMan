import 'package:flutter/material.dart';

import 'package:invenman/theme/app_ui.dart';

/// A titled group inside a card. It draws no box: the card is the only
/// surface, and the small caps title marks where the group starts.

class CardPanel extends StatelessWidget {
  final String title;
  final Widget child;
  final bool compact;
  final EdgeInsetsGeometry? padding;

  const CardPanel({
    super.key,
    required this.title,
    required this.child,
    this.compact = false,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: padding ?? const EdgeInsets.symmetric(vertical: AppSpace.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.8,
              color: cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpace.sm + 2),
          child,
        ],
      ),
    );
  }
}
