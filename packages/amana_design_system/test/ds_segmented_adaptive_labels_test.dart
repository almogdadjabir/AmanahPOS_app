import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _segments = [
  DsSegment('Cash', icon: Icons.wallet),
  DsSegment('Bankak', icon: Icons.credit_card),
  DsSegment('Split', icon: Icons.swap_horiz),
  DsSegment('On account', icon: Icons.book),
];

Future<void> _pump(
  WidgetTester t, {
  required double width,
  double scale = 1,
  TextDirection dir = TextDirection.ltr,
}) async {
  await t.pumpWidget(
    MaterialApp(
      theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 800),
          textScaler: TextScaler.linear(scale),
        ),
        child: Directionality(
          textDirection: dir,
          child: Scaffold(
            body: Center(
              child: SizedBox(
                width: width,
                child: DsSegmentedControl(
                  labelSelectedOnly: true,
                  showAllLabelsWhenFit: true,
                  selectedIndex: 0,
                  segments: _segments,
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  testWidgets('wide: every option shows its name', (t) async {
    await _pump(t, width: 700);
    for (final s in _segments) {
      expect(find.text(s.label), findsOneWidget, reason: s.label);
    }
  });

  testWidgets('too narrow for every name: falls back to selected-only', (
    t,
  ) async {
    await _pump(t, width: 320, scale: 2);
    expect(find.text('Cash'), findsOneWidget);
    expect(find.text('Bankak'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('RTL does not overflow', (t) async {
    await _pump(t, width: 360, dir: TextDirection.rtl);
    expect(t.takeException(), isNull);
  });
}
