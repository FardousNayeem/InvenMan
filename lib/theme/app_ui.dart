import 'package:flutter/material.dart';

import 'package:invenman/theme/app_accents.dart';

export 'package:invenman/theme/app_widgets.dart';

/// Spacing scale. Every gap and padding in the app picks one of these.
class AppSpace {
  const AppSpace._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

class AppUi {
  static const double pageHPadding = AppSpace.lg;
  static const double pageTopPadding = 2;
  static const double pageBottomPadding = AppSpace.lg;

  static const double controlHeightCompact = 48;
  static const double controlHeightRegular = 52;
  static const double controlGapCompact = AppSpace.sm;
  static const double controlGapRegular = 10;

  // One radius scale: badges 6, controls 10, inner tiles 12, cards 14,
  // dialogs and sheets 20.
  static const double pillRadius = 6;
  static const double controlRadius = 10;
  static const double innerRadius = 12;
  static const double cardRadius = 14;
  static const double dialogRadius = 20;

  static const double sectionGap = AppSpace.lg;
  static const double listGap = AppSpace.md;
  static const double tileGap = AppSpace.md;

  static const Duration fast = Duration(milliseconds: 140);
  static const Duration medium = Duration(milliseconds: 220);

  /// Money and stock counts: tabular figures so amounts line up in columns.
  static TextStyle figure([TextStyle? base]) {
    return (base ?? const TextStyle()).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
      fontWeight: base?.fontWeight ?? FontWeight.w700,
    );
  }

  /// Surfaces sit flat on the page. The tone step and a hairline separate
  /// them, so no shadow is drawn.
  static const List<BoxShadow> softShadow = [];

  /// Floating chrome (the bottom bar) keeps one short, faint shadow.
  static List<BoxShadow> shellShadow = [
    BoxShadow(
      blurRadius: 12,
      offset: const Offset(0, 4),
      color: Colors.black.withValues(alpha: 0.06),
    ),
  ];
}

/// Warm stone neutrals for light, graphite for dark. They replace the
/// seed-tinted surfaces so the accent is the only colour on screen.
class _Neutrals {
  final Color surface;
  final Color lowest;
  final Color low;
  final Color mid;
  final Color high;
  final Color highest;
  final Color onSurface;
  final Color onVariant;
  final Color outline;
  final Color outlineVariant;

  const _Neutrals({
    required this.surface,
    required this.lowest,
    required this.low,
    required this.mid,
    required this.high,
    required this.highest,
    required this.onSurface,
    required this.onVariant,
    required this.outline,
    required this.outlineVariant,
  });

  static const light = _Neutrals(
    surface: Color(0xFFF4F3EF),
    lowest: Color(0xFFFFFFFF),
    low: Color(0xFFFFFFFF),
    mid: Color(0xFFEFEEE9),
    high: Color(0xFFE9E7E1),
    highest: Color(0xFFE2E0D9),
    onSurface: Color(0xFF1C1B19),
    onVariant: Color(0xFF65625C),
    outline: Color(0xFF8E8B84),
    outlineVariant: Color(0xFFE4E1DA),
  );

  static const dark = _Neutrals(
    surface: Color(0xFF101113),
    lowest: Color(0xFF0B0C0D),
    low: Color(0xFF17181B),
    mid: Color(0xFF1C1D20),
    high: Color(0xFF232427),
    highest: Color(0xFF2B2C30),
    onSurface: Color(0xFFECEBE7),
    onVariant: Color(0xFFA19F99),
    outline: Color(0xFF6F6D69),
    outlineVariant: Color(0xFF26272A),
  );
}

TextTheme _textTheme(Color ink, Color muted) {
  return TextTheme(
    displaySmall: TextStyle(
      fontSize: 32,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.8,
      height: 1.15,
      color: ink,
    ),
    headlineMedium: TextStyle(
      fontSize: 26,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.6,
      height: 1.2,
      color: ink,
    ),
    headlineSmall: TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.45,
      height: 1.25,
      color: ink,
    ),
    titleLarge: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.25,
      height: 1.3,
      color: ink,
    ),
    titleMedium: TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.1,
      height: 1.35,
      color: ink,
    ),
    titleSmall: TextStyle(
      fontSize: 13.5,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
      height: 1.35,
      color: ink,
    ),
    bodyLarge: TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w400,
      height: 1.5,
      color: ink,
    ),
    bodyMedium: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w400,
      height: 1.45,
      color: ink,
    ),
    bodySmall: TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w400,
      height: 1.4,
      color: muted,
    ),
    labelLarge: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
      color: ink,
    ),
    labelMedium: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
      color: muted,
    ),
    labelSmall: TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.6,
      color: muted,
    ),
  );
}

ThemeData buildAppTheme(Brightness brightness, {AppAccent? accent}) {
  final chosen = accent ?? AppAccents.ink;
  final isDark = brightness == Brightness.dark;
  final n = isDark ? _Neutrals.dark : _Neutrals.light;

  // Fidelity keeps the primary close to the seed, so the accent reads as
  // chosen instead of washed out.
  final cs = ColorScheme.fromSeed(
    seedColor: chosen.seed,
    brightness: brightness,
    dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
  ).copyWith(
    surface: n.surface,
    onSurface: n.onSurface,
    onSurfaceVariant: n.onVariant,
    surfaceDim: n.surface,
    surfaceBright: n.low,
    surfaceContainerLowest: n.lowest,
    surfaceContainerLow: n.low,
    surfaceContainer: n.mid,
    surfaceContainerHigh: n.high,
    surfaceContainerHighest: n.highest,
    outline: n.outline,
    outlineVariant: n.outlineVariant,
    surfaceTint: Colors.transparent,
  );

  final text = _textTheme(n.onSurface, n.onVariant);
  final controlShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppUi.controlRadius),
  );
  const buttonText = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );
  const buttonPadding = EdgeInsets.symmetric(horizontal: 18);

  OutlineInputBorder inputBorder(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppUi.controlRadius),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  final hairline = BorderSide(color: cs.outlineVariant);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: cs,
    textTheme: text,
    scaffoldBackgroundColor: cs.surface,
    canvasColor: cs.surface,
    splashFactory: InkSparkle.constantTurbulenceSeedSplashFactory,
    hoverColor: cs.onSurface.withValues(alpha: 0.04),
    highlightColor: Colors.transparent,
    dividerColor: cs.outlineVariant,
    visualDensity: VisualDensity.standard,
    extensions: [
      ChartColors(bar: isDark ? chosen.chartDark : chosen.chartLight),
    ],
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
      },
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: cs.surface,
      foregroundColor: cs.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.headlineSmall,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: cs.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppUi.cardRadius),
        side: hairline,
      ),
      margin: EdgeInsets.zero,
    ),
    dividerTheme: DividerThemeData(
      color: cs.outlineVariant,
      thickness: 1,
      space: AppSpace.xl,
    ),
    listTileTheme: ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
      minVerticalPadding: 10,
      minTileHeight: 52,
      iconColor: cs.onSurfaceVariant,
      titleTextStyle: text.titleMedium,
      subtitleTextStyle: text.bodySmall,
      shape: controlShape,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: cs.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleTextStyle: text.titleLarge,
      contentTextStyle: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppUi.dialogRadius),
        side: hairline,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: cs.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: cs.surfaceContainerLow,
      elevation: 0,
      modalElevation: 0,
      showDragHandle: true,
      dragHandleColor: cs.outline.withValues(alpha: 0.5),
      dragHandleSize: const Size(36, 4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppUi.dialogRadius),
        ),
      ),
    ),
    drawerTheme: DrawerThemeData(
      backgroundColor: cs.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        elevation: 0,
        minimumSize: const Size(0, 46),
        padding: buttonPadding,
        shape: controlShape,
        textStyle: buttonText,
        animationDuration: AppUi.fast,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        minimumSize: const Size(0, 46),
        padding: buttonPadding,
        backgroundColor: cs.surfaceContainerHigh,
        foregroundColor: cs.onSurface,
        shape: controlShape,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, 46)),
        padding: const WidgetStatePropertyAll(buttonPadding),
        shape: WidgetStatePropertyAll(controlShape),
        textStyle: const WidgetStatePropertyAll(buttonText),
        foregroundColor: WidgetStatePropertyAll(cs.onSurface),
        side: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return BorderSide(color: cs.outlineVariant);
          }
          if (states.contains(WidgetState.hovered) ||
              states.contains(WidgetState.focused)) {
            return BorderSide(color: cs.outline);
          }
          return BorderSide(color: cs.outline.withValues(alpha: 0.45));
        }),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: controlShape,
        textStyle: buttonText,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(44, 44),
        shape: controlShape,
        foregroundColor: cs.onSurfaceVariant,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      backgroundColor: cs.primary,
      foregroundColor: cs.onPrimary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppUi.cardRadius),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, 42)),
        shape: WidgetStatePropertyAll(controlShape),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        side: WidgetStatePropertyAll(
          BorderSide(color: cs.outline.withValues(alpha: 0.45)),
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? cs.primary.withValues(alpha: isDark ? 0.22 : 0.10)
              : Colors.transparent,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? cs.primary
              : cs.onSurfaceVariant,
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: cs.surfaceContainerLow,
      selectedColor: cs.primary.withValues(alpha: isDark ? 0.22 : 0.10),
      disabledColor: cs.surfaceContainer,
      side: BorderSide(color: cs.outline.withValues(alpha: 0.35)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppUi.controlRadius),
      ),
      labelStyle: text.labelLarge?.copyWith(fontSize: 13),
      secondaryLabelStyle: text.labelLarge?.copyWith(
        fontSize: 13,
        color: cs.primary,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      showCheckmark: false,
      elevation: 0,
      pressElevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark ? cs.surfaceContainer : cs.surfaceContainerLowest,
      hoverColor: cs.onSurface.withValues(alpha: 0.02),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      labelStyle: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
      floatingLabelStyle: text.bodyMedium?.copyWith(
        color: cs.primary,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: text.bodyMedium?.copyWith(
        color: cs.onSurfaceVariant.withValues(alpha: 0.75),
      ),
      helperStyle: text.bodySmall,
      errorStyle: text.bodySmall?.copyWith(color: cs.error),
      prefixIconColor: cs.onSurfaceVariant,
      suffixIconColor: cs.onSurfaceVariant,
      border: inputBorder(cs.outline.withValues(alpha: 0.35)),
      enabledBorder: inputBorder(cs.outline.withValues(alpha: 0.35)),
      disabledBorder: inputBorder(cs.outlineVariant),
      focusedBorder: inputBorder(cs.primary, 1.5),
      errorBorder: inputBorder(cs.error),
      focusedErrorBorder: inputBorder(cs.error, 1.5),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? cs.onPrimary
            : cs.outline,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? cs.primary
            : cs.surfaceContainerHighest,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Colors.transparent
            : cs.outline.withValues(alpha: 0.4),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      side: BorderSide(color: cs.outline, width: 1.4),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? cs.primary : cs.outline,
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: cs.primary,
      linearTrackColor: cs.surfaceContainerHighest,
      circularTrackColor: Colors.transparent,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: cs.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.25),
      textStyle: text.bodyMedium,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppUi.innerRadius),
        side: hairline,
      ),
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(cs.surfaceContainerLow),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(3),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppUi.innerRadius),
            side: hairline,
          ),
        ),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 400),
      textStyle: text.labelMedium?.copyWith(color: cs.surface),
      decoration: BoxDecoration(
        color: cs.onSurface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(AppUi.pillRadius),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      backgroundColor: isDark ? cs.surfaceContainerHighest : n.onSurface,
      contentTextStyle: text.bodyMedium?.copyWith(
        color: isDark ? cs.onSurface : n.surface,
      ),
      actionTextColor: isDark ? cs.primary : cs.inversePrimary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppUi.controlRadius),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 66,
      elevation: 0,
      backgroundColor: cs.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      indicatorColor: cs.primary.withValues(alpha: isDark ? 0.22 : 0.10),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? cs.onSurface
              : cs.onSurfaceVariant,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        return IconThemeData(
          size: 22,
          color: states.contains(WidgetState.selected)
              ? cs.primary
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
