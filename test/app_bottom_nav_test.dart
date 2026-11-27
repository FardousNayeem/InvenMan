import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:invenman/components/home/app_bottom_nav.dart';

const items = [
  AppNavItem(
    label: 'Inventory',
    icon: Icons.inventory_2_outlined,
    selectedIcon: Icons.inventory_2,
  ),
  AppNavItem(
    label: 'Sales',
    icon: Icons.point_of_sale_outlined,
    selectedIcon: Icons.point_of_sale,
  ),
  AppNavItem(
    label: 'Installments',
    icon: Icons.calendar_month_outlined,
    selectedIcon: Icons.calendar_month,
  ),
  AppNavItem(
    label: 'Analytics',
    icon: Icons.insights_outlined,
    selectedIcon: Icons.insights,
  ),
  AppNavItem(
    label: 'History',
    icon: Icons.history_outlined,
    selectedIcon: Icons.history,
  ),
];

void main() {
  for (final width in [280.0, 320.0, 360.0, 412.0]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('one line per label at ${width}px, text x$scale', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              size: Size(width, 800),
              textScaler: TextScaler.linear(scale),
            ),
            child: MaterialApp(
              home: Scaffold(
                bottomNavigationBar: AppBottomNav(
                  items: items,
                  selectedIndex: 2,
                  onSelected: (_) {},
                ),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        for (final item in items) {
          final text = tester.widget<Text>(find.text(item.label));
          final fontSize = text.style!.fontSize!;
          final rendered = tester.getSize(find.text(item.label));
          // One line: the rendered box is no taller than one scaled line.
          expect(
            rendered.height,
            lessThanOrEqualTo(fontSize * scale * 1.3 + 0.5),
            reason: '${item.label} wrapped',
          );
          // Width after any FittedBox scale-down must fit inside the tab.
          final fitted = tester.getSize(
            find.ancestor(
              of: find.text(item.label),
              matching: find.byType(FittedBox),
            ),
          );
          final tabWidth = width / items.length;
          expect(fitted.width, lessThanOrEqualTo(tabWidth));
        }
      });
    }
  }

  test('font shrinks only when a label does not fit', () {
    const style = TextStyle(fontWeight: FontWeight.w600);
    final wide = AppBottomNav.fittingFontSize(
      labels: ['Installments'],
      labelWidth: 400,
      style: style,
      textScaler: TextScaler.noScaling,
    );
    final narrow = AppBottomNav.fittingFontSize(
      labels: ['Installments'],
      labelWidth: 90,
      style: style,
      textScaler: TextScaler.noScaling,
    );
    expect(wide, AppBottomNav.maxFontSize);
    expect(narrow, lessThan(AppBottomNav.maxFontSize));
  });
}
