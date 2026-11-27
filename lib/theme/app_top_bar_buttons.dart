import 'package:flutter/material.dart';
import 'package:invenman/theme/app_ui.dart';

class AppTopBarIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final String tooltip;

  const AppTopBarIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Tooltip(
      message: tooltip,
      // Fills the parent row height so it lines up with the sort and add
      // controls; 44 is the floor when no height is given.
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(AppUi.controlRadius),
            child: Ink(
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppUi.controlRadius),
                border: Border.all(color: cs.outlineVariant),
                boxShadow: AppUi.softShadow,
              ),
              child: Center(
                child: Icon(icon, size: 20, color: cs.onSurfaceVariant),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AppTopBarAddButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String label;

  const AppTopBarAddButton({
    super.key,
    required this.onPressed,
    this.label = 'Add',
  });

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.add_rounded, size: 18),
      label: Text(label),
      style: FilledButton.styleFrom(
        elevation: 0,
        // Infinite min height is clamped to the parent's height, so the
        // button matches the row instead of overflowing it.
        minimumSize: const Size(0, double.infinity),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppUi.controlRadius),
        ),
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.1,
        ),
      ),
    );
  }
}
