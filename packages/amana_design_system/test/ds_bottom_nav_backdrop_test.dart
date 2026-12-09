import 'dart:ui' as ui;

import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget harness({VoidCallback? onPageTap}) => MaterialApp(
  theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
  home: Stack(
    children: [
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPageTap,
        child: const SizedBox.expand(),
      ),
      const Align(
        alignment: Alignment.bottomCenter,
        child: DsBottomNavBackdrop(child: SizedBox(height: 96, width: double.infinity)),
      ),
    ],
  ),
);

void main() {
  tearDown(DsBackdropPerformance.resetForTest);

  testWidgets('blurs progressively, from nothing at the top to Figma\'s 8 at the bottom', (
    tester,
  ) async {
    await tester.pumpWidget(harness());
    final bands = tester.widgetList<BackdropFilter>(find.byType(BackdropFilter)).toList();
    final tops = [
      for (final b in find.byType(BackdropFilter).evaluate())
        tester.getTopLeft(find.byWidget(b.widget)).dy,
    ];

    expect(bands, hasLength(12));
    expect(tops, orderedEquals([...tops]..sort()), reason: 'bands run top to bottom');
    expect(bands.first.filter, ui.ImageFilter.blur(sigmaX: 8 * 0.5 / 12, sigmaY: 8 * 0.5 / 12));
    expect(bands.last.filter, ui.ImageFilter.blur(sigmaX: 8 * 11.5 / 12, sigmaY: 8 * 11.5 / 12));
  });

  testWidgets('drops the blur on a degraded device and keeps the wash', (tester) async {
    DsBackdropPerformance.degradeForTest();
    await tester.pumpWidget(harness());
    expect(find.byType(BackdropFilter), findsNothing);
    expect(
      find.descendant(of: find.byType(DsBottomNavBackdrop), matching: find.byType(DecoratedBox)),
      findsOneWidget,
    );
    final box = tester.widget<DecoratedBox>(
      find.descendant(of: find.byType(DsBottomNavBackdrop), matching: find.byType(DecoratedBox)),
    );
    final colors = ((box.decoration as BoxDecoration).gradient! as LinearGradient).colors;
    expect(
      colors.last.a,
      greaterThanOrEqualTo(0.9),
      reason: 'the wash must carry legibility alone',
    );
  });

  testWidgets('never takes a tap meant for the page', (tester) async {
    var taps = 0;
    await tester.pumpWidget(harness(onPageTap: () => taps++));
    await tester.tapAt(tester.getCenter(find.byType(DsBottomNavBackdrop)));
    expect(taps, 1);
  });

  testWidgets('a collapsed bar drops the strip blur and brings it back on expand', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
        home: DsCollapsibleNav(
          child: Scaffold(
            body: ListView(children: const [SizedBox(height: 3000)]),
            bottomNavigationBar: const DsBottomNavBackdrop(child: SizedBox(height: 96)),
          ),
        ),
      ),
    );
    expect(find.byType(BackdropFilter), findsWidgets);

    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsNothing);

    await tester.drag(find.byType(ListView), const Offset(0, 100));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(BackdropFilter), findsWidgets);
    await tester.pumpAndSettle();
  });
}
