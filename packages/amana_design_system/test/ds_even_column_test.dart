import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host(Widget child) => Directionality(
  textDirection: TextDirection.ltr,
  child: Align(
    alignment: Alignment.topLeft,
    child: SizedBox(width: 100, child: child),
  ),
);

double top(WidgetTester t, String k) => t.getTopLeft(find.byKey(ValueKey(k))).dy;

void main() {
  const kids = [
    SizedBox(key: ValueKey('a'), height: 100),
    SizedBox(key: ValueKey('b'), height: 100),
    SizedBox(key: ValueKey('c'), height: 50),
  ];

  testWidgets('splits the leftover into n+1 even slots on top of the gap', (t) async {
    // 500 - 250 - 2*8 = 234 leftover -> 58.5 per slot.
    await t.pumpWidget(host(const DsEvenColumn(minHeight: 500, gap: 8, children: kids)));
    expect(top(t, 'a'), 58.5);
    expect(top(t, 'b'), 58.5 + 100 + 8 + 58.5);
    expect(top(t, 'c'), 58.5 + 2 * (100 + 8 + 58.5));
    expect(t.getSize(find.byType(DsEvenColumn)), const Size(100, 500));
    expect(t.getSize(find.byKey(const ValueKey('a'))).width, 100);
  });

  testWidgets('grows past minHeight with plain gaps when content is taller', (t) async {
    await t.pumpWidget(host(const DsEvenColumn(minHeight: 200, gap: 8, children: kids)));
    expect(top(t, 'a'), 0);
    expect(top(t, 'b'), 108);
    expect(t.getSize(find.byType(DsEvenColumn)).height, 266);
  });

  testWidgets('hosts LayoutBuilder children inside a scroll view', (t) async {
    await t.pumpWidget(
      host(
        SizedBox(
          height: 300,
          child: SingleChildScrollView(
            child: DsEvenColumn(
              minHeight: 300,
              children: [
                LayoutBuilder(
                  builder: (_, c) =>
                      SizedBox(key: const ValueKey('lb'), height: 40, width: c.maxWidth),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(t.takeException(), isNull);
    expect(top(t, 'lb'), 130);
  });
}
