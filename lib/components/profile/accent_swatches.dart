import 'package:flutter/material.dart';

import 'package:invenman/models/shop_profile.dart';

class AccentSwatch {
  final String name;
  final int value;

  const AccentSwatch(this.name, this.value);
}

/// Dark, muted inks that stay legible on white paper and on cheap printers.
const List<AccentSwatch> accentSwatches = [
  AccentSwatch('Ink', ShopProfile.defaultAccent),
  AccentSwatch('Forest', 0xFF2F5D3A),
  AccentSwatch('Olive', 0xFF5B5E2A),
  AccentSwatch('Brown', 0xFF6B4A2E),
  AccentSwatch('Maroon', 0xFF7A2E3A),
  AccentSwatch('Rust', 0xFF8A4B2A),
  AccentSwatch('Slate', 0xFF4A5560),
  AccentSwatch('Charcoal', 0xFF3A3F45),
];

class AccentSwatchPicker extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onChanged;

  const AccentSwatchPicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final swatch in accentSwatches)
          Semantics(
            label: '${swatch.name} accent',
            button: true,
            selected: swatch.value == selected,
            excludeSemantics: true,
            child: Tooltip(
              message: swatch.name,
              child: InkResponse(
                onTap: () => onChanged(swatch.value),
                radius: 26,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Color(swatch.value),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: swatch.value == selected
                          ? cs.onSurface
                          : cs.outlineVariant,
                      width: swatch.value == selected ? 2 : 1,
                    ),
                  ),
                  child: swatch.value == selected
                      ? const Icon(
                          Icons.check_rounded,
                          size: 20,
                          color: Colors.white,
                        )
                      : null,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
