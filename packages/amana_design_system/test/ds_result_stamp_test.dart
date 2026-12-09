import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget app(DsMoneyFlightController c, {double radius = 150}) => MaterialApp(
  theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
  home: Center(
    child: RepaintBoundary(
      key: const ValueKey('stamp'),
      child: ColoredBox(
        color: const Color(0xFFF2F2F7),
        child: SizedBox.square(
          dimension: 420,
          child: Center(
            child: DsResultStamp(controller: c, radius: radius),
          ),
        ),
      ),
    ),
  ),
);

Future<void> pumpMs(WidgetTester t, double ms) =>
    t.pump(Duration(microseconds: (ms * 1000).round()));

void main() {
  test('radiusFor follows v14', () {
    expect(DsResultStamp.radiusFor(area: const Size(390, 400)), closeTo(179.4, 1e-9));
    expect(DsResultStamp.radiusFor(area: const Size(390, 300)), 146);
    expect(DsResultStamp.radiusFor(area: const Size(100, 80)), 56);
  });

  for (final (name, outcome) in [
    ('success', DsTransferOutcome.success),
    ('failure', DsTransferOutcome.failure),
  ]) {
    testWidgets('$name stamp is invisible before stampAt and opaque after landing', (t) async {
      final c = DsMoneyFlightController();
      await t.pumpWidget(app(c));
      final stamp = find.descendant(
        of: find.byType(DsResultStamp),
        matching: find.byType(CustomPaint),
      );
      expect(DsResultStamp.debugSealOpacity(c), 0);
      final tl = DsFlightTimeline(amount: 1e6, outcome: outcome);
      c.play(tl, vsync: t);
      await t.pump();
      await pumpMs(t, tl.stampAt - 1);
      expect(DsResultStamp.debugSealOpacity(c), 0);
      expect(t.renderObject(stamp.first), paintsNothing);
      await pumpMs(t, tl.landAt + 500 - (tl.stampAt - 1));
      expect(DsResultStamp.debugSealOpacity(c), 1);
      expect(t.renderObject(stamp.first), paints..rrect());
      c.dispose();
    });

    testWidgets('$name stamp golden at landAt + 600', (t) async {
      t.view.physicalSize = const Size(600, 600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final c = DsMoneyFlightController();
      await t.pumpWidget(app(c));
      final tl = DsFlightTimeline(amount: 1e6, outcome: outcome);
      c.play(tl, vsync: t);
      await t.pump();
      await pumpMs(t, tl.landAt + 600);
      await expectLater(
        find.byKey(const ValueKey('stamp')),
        matchesGoldenFile('golden/goldens/result_stamp_$name.png'),
      );
      c.dispose();
    });
  }
}
