import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:invenman/theme/app_accents.dart';

/// Theme mode (system, light, dark) and accent, saved on the device.
class ThemeProvider with ChangeNotifier {
  static const String _modeKey = 'themeMode';
  static const String _accentKey = 'themeAccent';

  /// Pre-accent versions stored only a dark/light flag.
  static const String _legacyDarkKey = 'isDark';

  static const ThemeMode defaultMode = ThemeMode.system;
  static const AppAccent defaultAccent = AppAccents.ink;

  ThemeMode _themeMode = defaultMode;
  AppAccent _accent = defaultAccent;

  bool get isDefault =>
      _themeMode == defaultMode && _accent.key == defaultAccent.key;

  Future<void> resetToDefault() async {
    _themeMode = defaultMode;
    _accent = defaultAccent;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_modeKey);
    await prefs.remove(_accentKey);
    await prefs.remove(_legacyDarkKey);
  }

  ThemeMode get themeMode => _themeMode;
  AppAccent get accent => _accent;

  ThemeProvider() {
    _load();
  }

  /// Whether dark is showing right now, including when following the system.
  bool isDarkIn(BuildContext context) => switch (_themeMode) {
    ThemeMode.dark => true,
    ThemeMode.light => false,
    ThemeMode.system =>
      MediaQuery.platformBrightnessOf(context) == Brightness.dark,
  };

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_modeKey, mode.name);
  }

  /// The header button: flips what is showing now to an explicit mode.
  Future<void> toggleTheme(BuildContext context) =>
      setThemeMode(isDarkIn(context) ? ThemeMode.light : ThemeMode.dark);

  Future<void> setAccent(AppAccent accent) async {
    if (accent.key == _accent.key) return;
    _accent = accent;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accentKey, accent.key);
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final storedMode = prefs.getString(_modeKey);
    if (storedMode != null) {
      _themeMode = ThemeMode.values.firstWhere(
        (m) => m.name == storedMode,
        orElse: () => defaultMode,
      );
    } else if (prefs.containsKey(_legacyDarkKey)) {
      _themeMode = prefs.getBool(_legacyDarkKey)!
          ? ThemeMode.dark
          : ThemeMode.light;
    }
    _accent = AppAccents.byKey(prefs.getString(_accentKey));
    notifyListeners();
  }
}
