import 'package:flutter/material.dart';

/// A selectable app accent. [seed] generates the Material colour scheme;
/// the chart colours are picked separately because a seed's primary is too
/// grey for bars. Every chart colour passed the dataviz palette validator
/// (lightness band, chroma floor, contrast) against the chart surface.
class AppAccent {
  final String key;
  final String label;
  final Color seed;
  final Color chartLight;
  final Color chartDark;

  const AppAccent({
    required this.key,
    required this.label,
    required this.seed,
    required this.chartLight,
    required this.chartDark,
  });
}

/// Ink is the default. No red accent: red already means loss, overdue and
/// delete in this app.
class AppAccents {
  const AppAccents._();

  static const ink = AppAccent(
    key: 'ink',
    label: 'Ink',
    seed: Color(0xFF2B4A7C),
    chartLight: Color(0xFF3A64A8),
    chartDark: Color(0xFF5B88D0),
  );

  static const all = <AppAccent>[
    ink,
    AppAccent(
      key: 'forest',
      label: 'Forest',
      seed: Color(0xFF2F5D3A),
      chartLight: Color(0xFF328546),
      chartDark: Color(0xFF378149),
    ),
    AppAccent(
      key: 'rust',
      label: 'Rust',
      seed: Color(0xFF8A4B2A),
      chartLight: Color(0xFF95512D),
      chartDark: Color(0xFFC36A3C),
    ),
    AppAccent(
      key: 'ochre',
      label: 'Ochre',
      seed: Color(0xFF8A6A1F),
      chartLight: Color(0xFF9E7D2E),
      chartDark: Color(0xFF9E7D2E),
    ),
    AppAccent(
      key: 'olive',
      label: 'Olive',
      seed: Color(0xFF5B5E2A),
      chartLight: Color(0xFF808532),
      chartDark: Color(0xFF83883A),
    ),
    AppAccent(
      key: 'teal',
      label: 'Teal',
      seed: Color(0xFF1F6B5C),
      chartLight: Color(0xFF0F8A72),
      chartDark: Color(0xFF26AB8B),
    ),
    AppAccent(
      key: 'purple',
      label: 'Purple',
      seed: Color(0xFF5B4A8B),
      chartLight: Color(0xFF55428A),
      chartDark: Color(0xFF6A53AC),
    ),
    // A grey chart fails the chroma floor, so Graphite borrows Ink's bars.
    AppAccent(
      key: 'graphite',
      label: 'Graphite',
      seed: Color(0xFF4A5560),
      chartLight: Color(0xFF3A64A8),
      chartDark: Color(0xFF5B88D0),
    ),
  ];

  static AppAccent byKey(String? key) =>
      all.firstWhere((a) => a.key == key, orElse: () => ink);
}
