import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host(Widget child) => MaterialApp(
  theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
  home: DsScaleScope.fixed(
    scale: 1,
    child: Scaffold(body: Center(child: child)),
  ),
);

List<Size> dotSizes(WidgetTester t) => [
  for (final e in find.byType(AnimatedContainer).evaluate()) e.size!,
];

void main() {
  testWidgets('dots: active 16x6, others 6x6', (t) async {
    await t.pumpWidget(host(const DsPagination.dots(count: 3, index: 1)));
    expect(dotSizes(t), [const Size(6, 6), const Size(16, 6), const Size(6, 6)]);
  });

  testWidgets('dots: width animates over 350 ms', (t) async {
    await t.pumpWidget(host(const DsPagination.dots(count: 3, index: 0)));
    await t.pumpWidget(host(const DsPagination.dots(count: 3, index: 1)));
    await t.pump(const Duration(milliseconds: 100));
    final mid = dotSizes(t)[1].width;
    expect(mid, greaterThan(6));
    expect(mid, lessThan(16));
    await t.pump(const Duration(milliseconds: 260));
    expect(dotSizes(t), [const Size(6, 6), const Size(16, 6), const Size(6, 6)]);
    final c = t.widget<AnimatedContainer>(find.byType(AnimatedContainer).first);
    expect(c.duration, const Duration(milliseconds: 350));
    expect(c.curve, DsMotion.sheet);
  });

  testWidgets('dots: hidden outside 2..10 cards', (t) async {
    await t.pumpWidget(host(const DsPagination.dots(count: 1, index: 0)));
    expect(find.byType(AnimatedContainer), findsNothing);
    await t.pumpWidget(host(const DsPagination.dots(count: 11, index: 0)));
    expect(find.byType(AnimatedContainer), findsNothing);
  });

  testWidgets('dots: a negative index marks no dot active', (t) async {
    await t.pumpWidget(host(const DsPagination.dots(count: 3, index: -1)));
    expect(dotSizes(t), [const Size(6, 6), const Size(6, 6), const Size(6, 6)]);
  });
}
