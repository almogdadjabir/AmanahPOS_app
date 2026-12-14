import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(
  theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
  home: Scaffold(
    body: Center(child: SizedBox(width: 340, child: child)),
  ),
);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('a full swipe commits once, a short one springs back without committing', (
    tester,
  ) async {
    var commits = 0;
    await tester.pumpWidget(_host(DsSwipeButton(label: 'Swipe to Pay', onCommit: () => commits++)));
    final start = tester.getTopLeft(find.byKey(DsSwipeButton.knobKey));

    await tester.drag(find.byKey(DsSwipeButton.knobKey), const Offset(100, 0));
    await _settle(tester);
    expect(commits, 0);
    expect(tester.getTopLeft(find.byKey(DsSwipeButton.knobKey)), start);

    await tester.drag(find.byKey(DsSwipeButton.knobKey), const Offset(400, 0));
    await tester.drag(find.byKey(DsSwipeButton.knobKey), const Offset(400, 0));
    await _settle(tester);
    expect(commits, 1);

    await tester.pump(DsSwipeButton.cooldown);
  });

  testWidgets(
    'a swipe past the threshold that the system cancels springs back without committing',
    (tester) async {
      var commits = 0;
      await tester.pumpWidget(
        _host(DsSwipeButton(label: 'Swipe to Pay', onCommit: () => commits++)),
      );
      final start = tester.getTopLeft(find.byKey(DsSwipeButton.knobKey));

      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(DsSwipeButton.knobKey)),
      );
      for (var i = 0; i < 30; i++) {
        await gesture.moveBy(const Offset(12, 0));
        await tester.pump();
      }
      await gesture.cancel();
      await _settle(tester);

      expect(commits, 0);
      expect(tester.getTopLeft(find.byKey(DsSwipeButton.knobKey)), start);

      await tester.drag(find.byKey(DsSwipeButton.knobKey), const Offset(400, 0));
      await _settle(tester);
      expect(commits, 1);
      await tester.pump(DsSwipeButton.cooldown);
    },
  );

  testWidgets('without onCommit it shows the disabled track, no glyphs, and ignores swipes', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const DsSwipeButton(label: 'Swipe to Pay', onCommit: null)));
    final ds = tester.element(find.byType(DsSwipeButton)).ds;

    final track = tester.widget<Container>(
      find
          .descendant(of: find.byKey(DsSwipeButton.trackKey), matching: find.byType(Container))
          .first,
    );
    expect((track.decoration! as ShapeDecoration).color, ds.color.globalForegroundDisabled);
    expect(find.byType(DsGlyphField), findsNothing);

    final start = tester.getTopLeft(find.byKey(DsSwipeButton.knobKey));
    await tester.drag(find.byKey(DsSwipeButton.knobKey), const Offset(400, 0));
    await _settle(tester);
    expect(tester.getTopLeft(find.byKey(DsSwipeButton.knobKey)), start);
  });

  testWidgets('a payment that stops loading hands the knob back for another swipe', (tester) async {
    var commits = 0;
    Widget build({required bool isLoading}) => _host(
      DsSwipeButton(label: 'Swipe to Pay', isLoading: isLoading, onCommit: () => commits++),
    );

    await tester.pumpWidget(build(isLoading: false));
    await tester.drag(find.byKey(DsSwipeButton.knobKey), const Offset(1000, 0));
    await tester.pumpWidget(build(isLoading: true));
    await tester.pumpWidget(build(isLoading: false));
    await _settle(tester);
    await tester.drag(find.byKey(DsSwipeButton.knobKey), const Offset(1000, 0));
    await _settle(tester);

    expect(commits, 2);
    await tester.pump(DsSwipeButton.cooldown);
  });
}
