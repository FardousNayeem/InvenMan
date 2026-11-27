import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:invenman/app/providers/theme_provider.dart';
import 'package:invenman/theme/app_accents.dart';
import 'package:invenman/theme/app_ui.dart';

/// Theme mode and accent picker. Changes apply live across the app.
class AppearanceSection extends StatelessWidget {
  const AppearanceSection({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    final cs = Theme.of(context).colorScheme;
    final labelStyle = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      color: cs.onSurfaceVariant,
    );

    return AppSectionCard(
      title: 'Appearance',
      subtitle: 'Default is the system theme with the Ink accent.',
      trailing: theme.isDefault
          ? null
          : TextButton(
              onPressed: theme.resetToDefault,
              child: const Text('Use default'),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Theme', style: labelStyle),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                icon: Icon(Icons.brightness_auto_outlined, size: 18),
                label: Text('System'),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                icon: Icon(Icons.light_mode_outlined, size: 18),
                label: Text('Light'),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                icon: Icon(Icons.dark_mode_outlined, size: 18),
                label: Text('Dark'),
              ),
            ],
            selected: {theme.themeMode},
            onSelectionChanged: (v) => theme.setThemeMode(v.first),
          ),
          const SizedBox(height: 18),
          Text('Accent', style: labelStyle),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              // Four per row on phones, all in one row when there is room.
              final perRow = constraints.maxWidth >= 560
                  ? AppAccents.all.length
                  : 4;
              final width = (constraints.maxWidth - (perRow - 1) * 8) / perRow;
              return Wrap(
                spacing: 8,
                runSpacing: 12,
                children: [
                  for (final accent in AppAccents.all)
                    SizedBox(
                      width: width,
                      child: _AccentOption(
                        accent: accent,
                        selected: accent.key == theme.accent.key,
                        isDefault:
                            accent.key == ThemeProvider.defaultAccent.key,
                        onTap: () => theme.setAccent(accent),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _AccentOption extends StatelessWidget {
  final AppAccent accent;
  final bool selected;
  final bool isDefault;
  final VoidCallback onTap;

  const _AccentOption({
    required this.accent,
    required this.selected,
    required this.isDefault,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    // Show the colour as it will actually look in the current brightness.
    final swatch = ColorScheme.fromSeed(
      seedColor: accent.seed,
      brightness: Theme.of(context).brightness,
    ).primary;
    final onSwatch =
        ThemeData.estimateBrightnessForColor(swatch) == Brightness.dark
        ? Colors.white
        : Colors.black;

    return Semantics(
      button: true,
      selected: selected,
      label: '${accent.label} accent${isDefault ? ', default' : ''}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppUi.innerRadius),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 40,
                height: 40,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? swatch : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: swatch,
                    shape: BoxShape.circle,
                  ),
                  child: selected
                      ? Icon(Icons.check_rounded, size: 18, color: onSwatch)
                      : null,
                ),
              ),
              const SizedBox(height: 6),
              // One line on phones: shrink rather than wrap.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  isDefault ? '${accent.label} (default)' : accent.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? cs.onSurface : cs.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
