import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const double _w = 300;
const double _max = _w - 8 - 56;

Widget host(Widget child, {bool reduceMotion = false}) => MaterialApp(
  theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
  builder: (context, c) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
    child: c!,
  ),
  home: Scaffold(
    body: Center(
      child: SizedBox(width: _w, child: child),
    ),
  ),
);

DsSwipeTrack track(
  DsSwipeTrackState state, {
  bool Function()? onCommit,
  String label = 'Swipe to send 1 000 UZS',
}) => DsSwipeTrack(label: label, state: state, onCommit: onCommit ?? () => true);

double knobDx(WidgetTester t) =>
    t.getTopLeft(find.byKey(DsSwipeTrack.knobKey)).dx -
    t.getTopLeft(find.byType(DsSwipeTrack)).dx -
    4;

Future<TestGesture> dragTo(WidgetTester t, double dx, {bool release = true}) async {
  final g = await t.startGesture(t.getCenter(find.byKey(DsSwipeTrack.knobKey)));
  for (var i = 1; i <= 10; i++) {
    await g.moveBy(Offset(dx / 10, 0));
    await t.pump(const Duration(milliseconds: 16));
  }
  if (release) {
    await g.up();
    await t.pump();
  }
  return g;
}

void main() {
  testWidgets('drag to 90% then release commits once', (t) async {
    var n = 0;
    await t.pumpWidget(host(track(DsSwipeTrackState.ready, onCommit: () => ++n > 0)));
    await dragTo(t, _max * 0.9);
    await t.pumpAndSettle();
    expect(n, 1);
    expect(knobDx(t), closeTo(_max, 0.5));
  });

  testWidgets('drag to 70% then release springs back, no commit', (t) async {
    var n = 0;
    await t.pumpWidget(host(track(DsSwipeTrackState.ready, onCommit: () => ++n > 0)));
    await dragTo(t, _max * 0.7);
    expect(knobDx(t), greaterThan(_max * 0.6));
    await t.pumpAndSettle();
    expect(n, 0);
    expect(knobDx(t), closeTo(0, 0.5));
  });

  testWidgets('disabled ignores drags', (t) async {
    var n = 0;
    await t.pumpWidget(host(track(DsSwipeTrackState.disabled, onCommit: () => ++n > 0)));
    await dragTo(t, _max * 0.95);
    await t.pumpAndSettle();
    expect(n, 0);
    expect(knobDx(t), closeTo(0, 0.5));
  });

  testWidgets('armed label shows past 85% while dragging', (t) async {
    await t.pumpWidget(host(track(DsSwipeTrackState.ready)));
    final g = await dragTo(t, _max * 0.9, release: false);
    expect(find.text('Release to send'), findsOneWidget);
    await g.moveBy(Offset(-_max * 0.3, 0));
    await t.pump();
    expect(find.text('Release to send'), findsNothing);
    await g.up();
    await t.pumpAndSettle();
  });

  testWidgets('sending shows a spinner, knob at end, ignores input', (t) async {
    var n = 0;
    await t.pumpWidget(host(track(DsSwipeTrackState.sending, onCommit: () => ++n > 0)));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(DsSwipeTrack.spinnerKey), findsOneWidget);
    expect(find.text('Sending…'), findsNothing);
    final box = t.getRect(find.byType(DsSwipeTrack));
    expect(t.getCenter(find.byKey(DsSwipeTrack.spinnerKey)).dx, closeTo(box.center.dx, 0.5));
    expect(knobDx(t), closeTo(_max, 0.5));
    final g = await t.startGesture(
      t.getCenter(find.byKey(DsSwipeTrack.knobKey)),
      kind: PointerDeviceKind.touch,
    );
    await g.moveBy(const Offset(-_max * 0.5, 0));
    await g.up();
    await t.pump(const Duration(milliseconds: 600));
    expect(knobDx(t), closeTo(_max, 0.5));
    expect(n, 0);
    expect(t.getSemantics(find.byType(DsSwipeTrack)).label, 'Sending…');
  });

  testWidgets('waiting shows its label and a knob spinner, and holds the knob', (t) async {
    var n = 0;
    await t.pumpWidget(
      host(
        DsSwipeTrack(
          label: 'Swipe to send',
          waitingLabel: 'Calculating commission…',
          state: DsSwipeTrackState.waiting,
          onCommit: () => ++n > 0,
        ),
      ),
    );
    expect(find.text('Calculating commission…'), findsOneWidget);
    expect(find.byKey(DsSwipeTrack.waitingKey), findsOneWidget);
    await dragTo(t, _max * 0.95);
    await t.pump(const Duration(milliseconds: 600));
    expect(n, 0);
    expect(knobDx(t), closeTo(0, 0.5));
    expect(t.getSemantics(find.byType(DsSwipeTrack)).label, 'Calculating commission…');
  });

  testWidgets('waiting -> ready restores the label and swipes again', (t) async {
    var n = 0;
    Widget at(DsSwipeTrackState s) => host(
      DsSwipeTrack(
        label: 'Swipe to send',
        waitingLabel: 'Calculating commission…',
        state: s,
        onCommit: () => ++n > 0,
      ),
    );
    await t.pumpWidget(at(DsSwipeTrackState.waiting));
    await t.pumpWidget(at(DsSwipeTrackState.ready));
    await t.pumpAndSettle();
    expect(find.text('Swipe to send'), findsOneWidget);
    expect(find.byKey(DsSwipeTrack.waitingKey), findsNothing);
    await dragTo(t, _max * 0.9);
    await t.pumpAndSettle();
    expect(n, 1);
  });

  testWidgets('a committed swipe locks the track until the state changes', (t) async {
    var n = 0;
    await t.pumpWidget(host(track(DsSwipeTrackState.ready, onCommit: () => ++n > 0)));
    await dragTo(t, _max * 0.9);
    await t.pumpAndSettle();
    await dragTo(t, -_max * 0.5);
    await t.pumpAndSettle();
    await dragTo(t, _max * 0.9);
    await t.pumpAndSettle();
    expect(n, 1);
  });

  testWidgets('sending -> ready springs back to 0', (t) async {
    await t.pumpWidget(host(track(DsSwipeTrackState.sending)));
    await t.pumpWidget(host(track(DsSwipeTrackState.ready)));
    await t.pump(const Duration(milliseconds: 100));
    expect(knobDx(t), lessThan(_max));
    expect(knobDx(t), greaterThan(0));
    await t.pumpAndSettle();
    expect(knobDx(t), closeTo(0, 0.5));
  });

  testWidgets('sending -> ready jumps when animations are disabled', (t) async {
    await t.pumpWidget(host(track(DsSwipeTrackState.sending), reduceMotion: true));
    await t.pumpWidget(host(track(DsSwipeTrackState.ready), reduceMotion: true));
    await t.pump();
    expect(knobDx(t), closeTo(0, 0.5));
  });

  testWidgets('done shows a check and rests at the end', (t) async {
    await t.pumpWidget(host(track(DsSwipeTrackState.done, label: 'Done')));
    await t.pumpAndSettle();
    expect(find.text('Done'), findsOneWidget);
    expect(knobDx(t), closeTo(_max, 0.5));
    expect(find.byKey(DsSwipeTrack.checkKey), findsOneWidget);
  });

  testWidgets('holds at end after commit until a non-sending state arrives', (t) async {
    var n = 0;
    await t.pumpWidget(host(track(DsSwipeTrackState.ready, onCommit: () => ++n > 0)));
    await dragTo(t, _max * 0.95);
    await t.pumpAndSettle();
    await t.pumpWidget(host(track(DsSwipeTrackState.ready, onCommit: () => ++n > 0)));
    await t.pumpAndSettle();
    expect(knobDx(t), closeTo(_max, 0.5));
    await t.pumpWidget(host(track(DsSwipeTrackState.sending, onCommit: () => ++n > 0)));
    await t.pumpWidget(host(track(DsSwipeTrackState.ready, onCommit: () => ++n > 0)));
    await t.pumpAndSettle();
    expect(knobDx(t), closeTo(0, 0.5));
    expect(n, 1);
  });

  testWidgets('committed then parent goes disabled springs back', (t) async {
    await t.pumpWidget(host(track(DsSwipeTrackState.ready)));
    await dragTo(t, _max * 0.95);
    await t.pumpAndSettle();
    await t.pumpWidget(host(track(DsSwipeTrackState.disabled)));
    await t.pumpAndSettle();
    expect(knobDx(t), closeTo(0, 0.5));
  });

  testWidgets('refused commit springs back and a second drag commits again', (t) async {
    var n = 0;
    await t.pumpWidget(host(track(DsSwipeTrackState.ready, onCommit: () => ++n > 1)));
    await dragTo(t, _max * 0.95);
    await t.pumpAndSettle();
    expect(n, 1);
    expect(knobDx(t), closeTo(0, 0.5));
    await dragTo(t, _max * 0.95);
    await t.pumpAndSettle();
    expect(n, 2);
    expect(knobDx(t), closeTo(_max, 0.5));
  });

  testWidgets('gesture cancel springs back and never commits', (t) async {
    var n = 0;
    await t.pumpWidget(host(track(DsSwipeTrackState.ready, onCommit: () => ++n > 0)));
    final g = await dragTo(t, _max * 0.95, release: false);
    await g.cancel();
    await t.pumpAndSettle();
    expect(n, 0);
    expect(knobDx(t), closeTo(0, 0.5));
  });

  testWidgets('ready -> disabled mid-drag ends the drag, release does not commit', (t) async {
    var n = 0;
    await t.pumpWidget(host(track(DsSwipeTrackState.ready, onCommit: () => ++n > 0)));
    final g = await dragTo(t, _max * 0.95, release: false);
    await t.pumpWidget(host(track(DsSwipeTrackState.disabled, onCommit: () => ++n > 0)));
    await g.up();
    await t.pumpAndSettle();
    expect(n, 0);
    expect(knobDx(t), closeTo(0, 0.5));
  });
}
