import 'support/load_geist.dart';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_design_system/src/primitives/ds_money_flight.dart' show dsOklch;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

DsFlightTimeline ok() => DsFlightTimeline(amount: 2e7, outcome: DsTransferOutcome.success);
DsFlightTimeline fail() => DsFlightTimeline(amount: 2e7, outcome: DsTransferOutcome.failure);

const Size _area = Size(390, 760);
const Rect _from = Rect.fromLTWH(16, 120, 358, 225);
const Rect _to = Rect.fromLTWH(16, 460, 358, 225);

class _Host extends StatefulWidget {
  const _Host({required this.controller, this.creditTextBuilder, super.key});

  final DsMoneyFlightController controller;
  final String Function(double progress)? creditTextBuilder;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> with TickerProviderStateMixin {
  @override
  Widget build(BuildContext context) => DsMoneyFlight(
    controller: widget.controller,
    fromRect: _from,
    toRect: _to,
    debitText: '−20 000 000 UZS',
    creditText: '+20 000 000 UZS',
    creditTextBuilder: widget.creditTextBuilder,
    declinedText: 'Declined',
  );
}

Widget app(Widget child, {bool reduceMotion = false}) => MaterialApp(
  theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
  builder: (context, c) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
    child: c!,
  ),
  home: DsScaleScope.fixed(
    scale: 1,
    child: Center(
      child: RepaintBoundary(
        key: const ValueKey('flight'),
        child: ColoredBox(
          color: const Color(0xFFF2F2F7),
          child: SizedBox.fromSize(size: _area, child: child),
        ),
      ),
    ),
  ),
);

Future<void> pumpMs(WidgetTester t, double ms) =>
    t.pump(Duration(microseconds: (ms * 1000).round()));

void main() {
  setUpAll(loadGeist);

  test('oklch converts to sRGB', () {
    expect(dsOklch(1, 0, 0), const Color(0xFFFFFFFF));
    expect(dsOklch(0.628, 0.2577, 29.23), const Color(0xFFFF0000));
    expect(dsOklch(0.6, 0.11, 140), const Color(0xFF5B904F));
    expect(dsOklch(0.95, 0.035, 85), const Color(0xFFF9EDD5));
  });

  testWidgets('play completes after t.end, the ticker keeps running for the stamp', (t) async {
    final c = DsMoneyFlightController();
    final key = GlobalKey<_HostState>();
    await t.pumpWidget(app(_Host(controller: c, key: key)));
    final tl = ok();
    var done = false;
    c.play(tl, vsync: key.currentState!).then((_) => done = true);
    await t.pump();
    await pumpMs(t, tl.end - 10);
    expect(done, isFalse);
    expect(c.scene, isNotNull);
    await pumpMs(t, 20);
    expect(done, isTrue);
    await pumpMs(t, 300);
    expect(c.atMs, greaterThan(tl.end + 250));
    c.dispose();
  });

  testWidgets('reduced motion completes on the next frame at t.end', (t) async {
    final c = DsMoneyFlightController();
    final key = GlobalKey<_HostState>();
    await t.pumpWidget(app(_Host(controller: c, key: key), reduceMotion: true));
    final tl = fail();
    var done = false;
    c.play(tl, vsync: key.currentState!).then((_) => done = true);
    await t.pump();
    await t.pump();
    expect(done, isTrue);
    expect(c.atMs, tl.end);
    await pumpMs(t, 500);
    expect(c.atMs, tl.end);
    c.dispose();
  });

  testWidgets('stop mid-flight then dispose throws nothing', (t) async {
    final c = DsMoneyFlightController();
    final key = GlobalKey<_HostState>();
    await t.pumpWidget(app(_Host(controller: c, key: key)));
    var done = false;
    c.play(ok(), vsync: key.currentState!).then((_) => done = true);
    await t.pump();
    await pumpMs(t, 900);
    c.stop();
    await t.pump();
    expect(done, isTrue);
    c.dispose();
    await t.pumpWidget(const SizedBox());
    await pumpMs(t, 500);
    expect(t.takeException(), isNull);
  });

  testWidgets('seek shows a still frame without ticking', (t) async {
    final c = DsMoneyFlightController();
    final tl = ok();
    c.seek(tl, 900);
    await t.pumpWidget(app(_Host(controller: c)));
    await pumpMs(t, 500);
    expect(c.atMs, 900);
    expect(c.scene!.debitOpacity, greaterThan(0));
    c.dispose();
  });

  testWidgets('credit pill counts up and re-lays out only on change', (t) async {
    final c = DsMoneyFlightController();
    final key = GlobalKey<_HostState>();
    final seen = <double>[];
    String label(double p) {
      seen.add(p);
      return '+${(2e7 * p).round()} UZS';
    }

    await t.pumpWidget(app(_Host(controller: c, creditTextBuilder: label, key: key)));
    final tl = ok();
    c.play(tl, vsync: key.currentState!);
    await t.pump();
    await pumpMs(t, tl.l0 + tl.d + 100);
    final early = c.debugCreditText;
    await pumpMs(t, tl.lastLand - 100 - (tl.l0 + tl.d + 100));
    final late = c.debugCreditText;
    expect(early, isNotNull);
    expect(late, isNot(early));
    expect(seen, everyElement(greaterThanOrEqualTo(1 / tl.n)));

    await pumpMs(t, 110);
    final layouts = c.debugCreditLayouts;
    final calls = seen.length;
    for (var i = 0; i < 5; i++) {
      await pumpMs(t, 16);
    }
    expect(seen.length, greaterThan(calls));
    expect(c.debugCreditText, '+20000000 UZS');
    expect(c.debugCreditLayouts, layouts);
    c.dispose();
  });

  testWidgets('failure keeps the declined text and ignores the builder', (t) async {
    final c = DsMoneyFlightController();
    final key = GlobalKey<_HostState>();
    var calls = 0;
    await t.pumpWidget(app(_Host(controller: c, creditTextBuilder: (_) => '${++calls}', key: key)));
    final tl = fail();
    c.play(tl, vsync: key.currentState!);
    await t.pump();
    await pumpMs(t, tl.l0 + tl.fwd + 200);
    expect(calls, 0);
    c.dispose();
  });

  testWidgets('ignores pointers and paints mid-flight', (t) async {
    final c = DsMoneyFlightController();
    final key = GlobalKey<_HostState>();
    await t.pumpWidget(app(_Host(controller: c, key: key)));
    expect(
      find.descendant(of: find.byType(DsMoneyFlight), matching: find.byType(IgnorePointer)),
      findsWidgets,
    );
    final paint = find.descendant(
      of: find.byType(DsMoneyFlight),
      matching: find.byType(CustomPaint),
    );
    expect(t.renderObject(paint.first), paintsNothing);
    c.play(ok(), vsync: key.currentState!);
    await t.pump();
    await pumpMs(t, 900);
    expect(t.renderObject(paint.first), paints..rrect());
    c.dispose();
  });

  for (final (name, outcome) in [
    ('success', DsTransferOutcome.success),
    ('failure', DsTransferOutcome.failure),
  ]) {
    testWidgets('haptics at stampAt for $name', (t) async {
      final calls = <String>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
        call,
      ) async {
        if (call.method == 'HapticFeedback.vibrate') calls.add(call.arguments as String);
        return null;
      });
      addTearDown(
        () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final c = DsMoneyFlightController();
      final key = GlobalKey<_HostState>();
      await t.pumpWidget(app(_Host(controller: c, key: key)));
      final tl = DsFlightTimeline(amount: 2e7, outcome: outcome);
      c.play(tl, vsync: key.currentState!);
      await t.pump();
      await pumpMs(t, tl.stampAt - 5);
      expect(calls, isEmpty);
      for (var i = 0; i < 20; i++) {
        await pumpMs(t, 16);
      }
      expect(
        calls,
        outcome == DsTransferOutcome.success
            ? ['HapticFeedbackType.heavyImpact', 'HapticFeedbackType.mediumImpact']
            : List.filled(3, 'HapticFeedbackType.heavyImpact'),
      );
      c.dispose();
    });

    testWidgets('mid-flight golden $name', (t) async {
      t.view.physicalSize = const Size(600, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final c = DsMoneyFlightController();
      final key = GlobalKey<_HostState>();
      await t.pumpWidget(app(_Host(controller: c, key: key)));
      final tl = DsFlightTimeline(amount: 2e7, outcome: outcome);
      c.play(tl, vsync: key.currentState!);
      await t.pump();
      await pumpMs(t, tl.l0 + tl.fwd + 200);
      await expectLater(
        find.byKey(const ValueKey('flight')),
        matchesGoldenFile('golden/goldens/money_flight_$name.png'),
      );
      c.dispose();
    });
  }
}
