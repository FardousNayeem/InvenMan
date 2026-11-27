import 'package:flutter/material.dart';

import 'package:invenman/theme/app_accents.dart';

export 'package:invenman/theme/app_widgets.dart';

class AppUi {
  static const double pageHPadding = 16;
  static const double pageTopPadding = 2;
  static const double pageBottomPadding = 16;

  static const double controlHeightCompact = 50;
  static const double controlHeightRegular = 56;
  static const double controlGapCompact = 8;
  static const double controlGapRegular = 10;

  // Tapered corners, one scale everywhere: controls 10, inner tiles 12,
  // cards 16, dialogs 18. Badges and chips use 8.
  static const double controlRadius = 10;
  static const double cardRadius = 16;
  static const double innerRadius = 12;
  static const double pillRadius = 8;
  static const double dialogRadius = 18;

  static const double sectionGap = 14;
  static const double listGap = 12;
  static const double tileGap = 10;

  /// Money and stock counts: tabular figures so amounts line up in columns.
  static TextStyle figure([TextStyle? base]) {
    return (base ?? const TextStyle()).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
      fontWeight: base?.fontWeight ?? FontWeight.w700,
    );
  }

  static List<BoxShadow> softShadow = [
    BoxShadow(
      blurRadius: 16,
      offset: const Offset(0, 6),
      color: Colors.black.withValues(alpha: 0.045),
    ),
  ];

  static List<BoxShadow> shellShadow = [
    BoxShadow(
      blurRadius: 18,
      offset: const Offset(0, 8),
      color: Colors.black.withValues(alpha: 0.07),
    ),
  ];
}

ThemeData buildAppTheme(Brightness brightness, {AppAccent? accent}) {
  final chosen = accent ?? AppAccents.ink;
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: chosen.seed,
      brightness: brightness,
    ),
    extensions: [
      ChartColors(
        bar: brightness == Brightness.dark
            ? chosen.chartDark
            : chosen.chartLight,
      ),
    ],
  );

  final cs = base.colorScheme;

  return base.copyWith(
    scaffoldBackgroundColor: cs.surface,
    splashFactory: InkRipple.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: cs.surface,
      surfaceTintColor: cs.surfaceTint,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: cs.onSurface,
        fontSize: 22,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: cs.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppUi.cardRadius),
      ),
      margin: EdgeInsets.zero,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppUi.dialogRadius),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        elevation: 0,
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppUi.controlRadius),
        ),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.1,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppUi.controlRadius),
        ),
        side: BorderSide(color: cs.outlineVariant),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.1,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cs.surfaceContainerLow,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      labelStyle: TextStyle(
        color: cs.onSurfaceVariant,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: TextStyle(
        color: cs.onSurfaceVariant.withValues(alpha: 0.9),
        fontWeight: FontWeight.w500,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppUi.controlRadius),
        borderSide: BorderSide(color: cs.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppUi.controlRadius),
        borderSide: BorderSide(color: cs.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppUi.controlRadius),
        borderSide: BorderSide(color: cs.primary, width: 1.2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppUi.controlRadius),
        borderSide: BorderSide(color: cs.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppUi.controlRadius),
        borderSide: BorderSide(color: cs.error, width: 1.2),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppUi.controlRadius),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      backgroundColor: cs.surfaceContainerLow,
      indicatorColor: cs.secondaryContainer,
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: cs.onSurface,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        return IconThemeData(
          size: 22,
          color: states.contains(WidgetState.selected)
              ? cs.onSecondaryContainer
              : cs.onSurfaceVariant,
        );
      }),
    ),
  );
}

/// Chart bar colour for the active accent and brightness. Read with
/// `Theme.of(context).extension<ChartColors>()`.
class ChartColors extends ThemeExtension<ChartColors> {
  final Color bar;

  const ChartColors({required this.bar});

  @override
  ChartColors copyWith({Color? bar}) => ChartColors(bar: bar ?? this.bar);

  @override
  ChartColors lerp(ThemeExtension<ChartColors>? other, double t) {
    if (other is! ChartColors) return this;
    return ChartColors(bar: Color.lerp(bar, other.bar, t)!);
  }
}
