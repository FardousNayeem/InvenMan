import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:invenman/app/providers/theme_provider.dart';
import 'package:invenman/components/home/drawer_shop_card.dart';
import 'package:invenman/theme/app_accents.dart';
import 'package:invenman/theme/app_ui.dart';

Future<ThemeProvider> loaded() async {
  final p = ThemeProvider();
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
  return p;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('fresh install uses the default: system theme, Ink accent', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await loaded();
    expect(p.themeMode, ThemeMode.system);
    expect(p.accent.key, 'ink');
    expect(p.isDefault, isTrue);
  });

  test('old dark flag carries over as explicit dark', () async {
    SharedPreferences.setMockInitialValues({'isDark': true});
    expect((await loaded()).themeMode, ThemeMode.dark);
  });

  test('choices persist and reset returns to default', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await loaded();
    await p.setThemeMode(ThemeMode.dark);
    await p.setAccent(AppAccents.byKey('forest'));

    final reopened = await loaded();
    expect(reopened.themeMode, ThemeMode.dark);
    expect(reopened.accent.key, 'forest');
    expect(reopened.isDefault, isFalse);

    await reopened.resetToDefault();
    final again = await loaded();
    expect(again.isDefault, isTrue);
  });

  test('accents: unique keys, Ink first and default, no red', () {
    final keys = AppAccents.all.map((a) => a.key).toList();
    expect(keys.toSet().length, keys.length);
    expect(AppAccents.all.first.key, 'ink');
    expect(AppAccents.byKey('missing').key, 'ink');
    for (final a in AppAccents.all) {
      final hue = HSLColor.fromColor(a.seed).hue;
      final isRed =
          (hue < 15 || hue > 345) &&
          HSLColor.fromColor(a.seed).saturation > 0.4;
      expect(isRed, isFalse, reason: '${a.label} reads as the loss colour');
    }
  });

  test('theme carries the accent chart colour per brightness', () {
    final accent = AppAccents.byKey('rust');
    expect(
      buildAppTheme(
        Brightness.light,
        accent: accent,
      ).extension<ChartColors>()!.bar,
      accent.chartLight,
    );
    expect(
      buildAppTheme(
        Brightness.dark,
        accent: accent,
      ).extension<ChartColors>()!.bar,
      accent.chartDark,
    );
  });

  test('shop card initials', () {
    expect(DrawerShopCard.initials('Rahman Electronics'), 'RE');
    expect(DrawerShopCard.initials('  nayeem  telecom house '), 'NT');
    expect(DrawerShopCard.initials('Solo'), 'S');
    expect(DrawerShopCard.initials(''), '');
  });
}
