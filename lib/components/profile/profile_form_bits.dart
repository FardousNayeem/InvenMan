import 'package:flutter/material.dart';

import 'package:invenman/theme/app_ui.dart';

class ProfileGap extends StatelessWidget {
  const ProfileGap({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox(height: 12);
}

class ProfileFieldLabel extends StatelessWidget {
  final String text;

  const ProfileFieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Small grey note under a field.
class ProfileHint extends StatelessWidget {
  final String text;

  const ProfileHint(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12.5,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        fontWeight: FontWeight.w600,
        height: 1.35,
      ),
    );
  }
}

class ProfileNotice extends StatelessWidget {
  final String text;
  final Color color;
  final IconData icon;

  const ProfileNotice({
    super.key,
    required this.text,
    required this.color,
    this.icon = Icons.error_outline_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppUi.innerRadius),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
