// Figma draws the bottom-left slot empty on the registration screens and as
// biometric unlock on the lock screen, so the slot is optional and the layout
// must not shift when it is absent.
import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(
  theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
  home: DsScaleScope.fixed(
    scale: 1,
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('every digit reports itself', (tester) async {
    final pressed = <String>[];

    await tester.pumpWidget(_host(DsKeypad(onDigit: pressed.add, onBackspace: () {})));

    for (final digit in ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0']) {
      await tester.tap(find.text(digit));
    }

    expect(pressed, ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0']);
  });

  testWidgets('backspace is separate from the digits', (tester) async {
    var deletes = 0;

    await tester.pumpWidget(_host(DsKeypad(onDigit: (_) {}, onBackspace: () => deletes++)));
    await tester.tap(find.byIcon(PhosphorIconsFill.backspace));

    expect(deletes, 1);
  });

  testWidgets('the action slot is empty unless an icon is given', (tester) async {
    await tester.pumpWidget(_host(DsKeypad(onDigit: (_) {}, onBackspace: () {})));
    final withoutAction = tester.getSize(find.byType(DsKeypad));

    expect(find.byIcon(PhosphorIconsFill.scanSmiley), findsNothing);

    var actions = 0;
    await tester.pumpWidget(
      _host(
        DsKeypad(
          onDigit: (_) {},
          onBackspace: () {},
          action: PhosphorIconsFill.scanSmiley,
          onAction: () => actions++,
        ),
      ),
    );

    expect(tester.getSize(find.byType(DsKeypad)), withoutAction);

    await tester.tap(find.byIcon(PhosphorIconsFill.scanSmiley));
    expect(actions, 1);
  });

  testWidgets('a null digit handler locks the pad', (tester) async {
    var deletes = 0;

    await tester.pumpWidget(_host(DsKeypad(onDigit: null, onBackspace: () => deletes++)));

    await tester.tap(find.text('5'));
    await tester.tap(find.byIcon(PhosphorIconsFill.backspace));

    expect(deletes, 1, reason: 'backspace stays live so a stuck PIN can be cleared');
  });

  double scaleOf(WidgetTester tester, String digit) => tester
      .widget<AnimatedScale>(
        find.ancestor(of: find.text(digit), matching: find.byType(AnimatedScale)).first,
      )
      .scale;

  testWidgets('a key shows its press on touch-down, even inside a scroll view', (tester) async {
    await tester.pumpWidget(
      _host(
        SingleChildScrollView(
          child: DsKeypad(onDigit: (_) {}, onBackspace: () {}),
        ),
      ),
    );
    final gesture = await tester.startGesture(tester.getCenter(find.text('5')));
    await tester.pump();
    expect(scaleOf(tester, '5'), lessThan(1));
    expect(scaleOf(tester, '4'), 1);

    await gesture.up();
    await tester.pump();
    expect(scaleOf(tester, '5'), 1);
  });

  testWidgets('a disabled key shows no press', (tester) async {
    await tester.pumpWidget(_host(const DsKeypad(onDigit: null, onBackspace: null)));
    final gesture = await tester.startGesture(tester.getCenter(find.text('5')));
    await tester.pump();
    expect(scaleOf(tester, '5'), 1);
    await gesture.up();
  });

  testWidgets('a key ticks the haptic once, on touch-down; a disabled key stays silent', (
    tester,
  ) async {
    final haptics = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) {
      if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments);
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await tester.pumpWidget(_host(DsKeypad(onDigit: (_) {}, onBackspace: () {})));
    final gesture = await tester.startGesture(tester.getCenter(find.text('5')));
    await tester.pump();
    expect(haptics, ['HapticFeedbackType.lightImpact']);
    await gesture.up();
    await tester.pump();
    expect(haptics, hasLength(1));

    await tester.pumpWidget(_host(const DsKeypad(onDigit: null, onBackspace: null)));
    await tester.tap(find.text('5'));
    expect(haptics, hasLength(1));
  });

  testWidgets('iOS keeps the native selection tick', (tester) async {
    final haptics = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) {
      if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments);
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await tester.pumpWidget(_host(DsKeypad(onDigit: (_) {}, onBackspace: () {})));
    await tester.tap(find.text('5'));
    expect(haptics, ['HapticFeedbackType.selectionClick']);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
