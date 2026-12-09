// The tabs are drawn at a fixed width, so a narrow bar used to overflow.
import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

List<DsTabBarItem> tabs(int n) => [
  for (var i = 0; i < n; i++)
    DsTabBarItem(icon: PhosphorIconsFill.house, label: 'Tab $i', badge: i == 1 ? '9' : null),
];

void main() {
  for (final count in [2, 3, 4, 5]) {
    for (final width in [280.0, 320.0, 360.0, 412.0]) {
      for (final showAi in [false, true]) {
        testWidgets('$count tabs at ${width.toInt()}pt (ai: $showAi) fit', (tester) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: width,
                    child: DsTabBar(
                      items: tabs(count),
                      selectedIndex: 0,
                      onItemTap: (_) {},
                      aiTitle: 'AI',
                      showAi: showAi,
                      onAiTap: () {},
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
