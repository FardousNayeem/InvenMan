import 'package:flutter/material.dart';
import 'package:invenman/theme/app_ui.dart';

class InlineBadge extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;
  final EdgeInsetsGeometry padding;

  const InlineBadge({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
    this.padding = const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppUi.pillRadius),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
          color: foreground,
        ),
      ),
    );
  }
}
