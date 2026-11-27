import 'package:flutter/material.dart';

import 'package:invenman/theme/app_ui.dart';

class AppNavItem {
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const AppNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });
}

/// Bottom tab bar whose labels always stay on one line. Material's
/// NavigationBar wraps long labels ("Installments") on narrow phones, so
/// this bar measures every label at the real tab width and system text size
/// and picks one shared font size that fits them all.
class AppBottomNav extends StatelessWidget {
  final List<AppNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const double maxFontSize = 12;
  static const double minFontSize = 9;

  /// Space between a label and the edge of its tab, each side.
  static const double labelPadding = 2;

  const AppBottomNav({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  /// Largest size in 0.5 steps (between [minFontSize] and [maxFontSize])
  /// at which the widest label fits [labelWidth].
  static double fittingFontSize({
    required List<String> labels,
    required double labelWidth,
    required TextStyle style,
    required TextScaler textScaler,
  }) {
    for (var size = maxFontSize; size >= minFontSize; size -= 0.5) {
      final fits = labels.every((label) {
        final painter = TextPainter(
          text: TextSpan(
            text: label,
            style: style.copyWith(fontSize: size),
          ),
          maxLines: 1,
          textDirection: TextDirection.ltr,
          textScaler: textScaler,
        )..layout();
        final width = painter.width;
        painter.dispose();
        return width <= labelWidth;
      });
      if (fits) return size;
    }
    return minFontSize;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textScaler = MediaQuery.textScalerOf(context);

    return Material(
      color: cs.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppUi.cardRadius),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabWidth = constraints.maxWidth / items.length;
          const baseStyle = TextStyle(
            fontWeight: FontWeight.w600,
            letterSpacing: -0.1,
            height: 1.2,
          );
          final fontSize = fittingFontSize(
            labels: [for (final i in items) i.label],
            labelWidth: tabWidth - labelPadding * 2,
            style: baseStyle,
            textScaler: textScaler,
          );

          // Grows with large system text instead of clipping the label:
          // padding 16 + indicator 30 + gap 4 + one label line.
          final lineHeight = textScaler.scale(fontSize) * 1.2;
          final height = (50 + lineHeight + 2).clamp(68.0, 120.0);

          return SizedBox(
            height: height,
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: _NavTab(
                      item: items[i],
                      selected: i == selectedIndex,
                      labelStyle: baseStyle.copyWith(fontSize: fontSize),
                      onTap: () => onSelected(i),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  final AppNavItem item;
  final bool selected;
  final TextStyle labelStyle;
  final VoidCallback onTap;

  const _NavTab({
    required this.item,
    required this.selected,
    required this.labelStyle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = selected ? cs.onSurface : cs.onSurfaceVariant;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppUi.innerRadius),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppBottomNav.labelPadding,
            vertical: 8,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                width: 52,
                height: 30,
                decoration: BoxDecoration(
                  color: selected
                      ? cs.primary.withValues(alpha: isDark ? 0.22 : 0.10)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppUi.controlRadius),
                ),
                child: Icon(
                  selected ? item.selectedIcon : item.icon,
                  size: 22,
                  color: selected ? cs.primary : color,
                ),
              ),
              const SizedBox(height: 4),
              // The font size is already chosen to fit; scaleDown is a last
              // resort for widths below the minimum font size.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  item.label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                  style: labelStyle.copyWith(
                    color: color,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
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
