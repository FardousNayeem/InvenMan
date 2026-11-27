/// Flat stand-in for a details screen hero when there is no photo, or the
/// photo file is missing.
library;

import 'package:flutter/material.dart';

class HeroPlaceholder extends StatelessWidget {
  final IconData icon;
  final String? label;
  final double iconSize;

  const HeroPlaceholder({
    super.key,
    this.icon = Icons.image_outlined,
    this.label,
    this.iconSize = 56,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = label?.trim() ?? '';

    return ColoredBox(
      color: cs.surfaceContainerHighest,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: iconSize, color: cs.onSurfaceVariant),
              if (text.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
