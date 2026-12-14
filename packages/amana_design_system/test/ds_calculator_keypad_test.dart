import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host(Widget child) => MaterialApp(
  theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
  home: DsScaleScope.fixed(
    scale: 1,
    child: Scaffold(
      body: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  ),
);

Finder key(String k) => find.byKey(ValueKey('ds-calc-key-$k'));

void main() {
  test('stagger follows 140 + (3 − row)·28 + col·14', () {
    expect(DsCalculatorKeypad.revealDelay(0, 0), const Duration(milliseconds: 224));
    expect(DsCalculatorKeypad.revealDelay(3, 3), const Duration(milliseconds: 182));
    expect(DsCalculatorKeypad.revealDelay(1, 2), const Duration(milliseconds: 224));
  });

  testWidgets('lays out 16 keys in phone order (1 2 3 on top) and reports taps', (t) async {
    final pressed = <String>[];
    await t.pumpWidget(host(DsCalculatorKeypad(onKey: pressed.add)));
    await t.pumpAndSettle();
    expect(DsCalculatorKeypad.keys, [
      '1',
      '2',
      '3',
      '÷',
      '4',
      '5',
      '6',
      '×',
      '7',
      '8',
      '9',
      '−',
      '000',
      '0',
      '⌫',
      '+',
    ]);
    for (final k in DsCalculatorKeypad.keys) {
      expect(key(k), findsOneWidget, reason: k);
    }
    await t.tap(key('7'));
    await t.tap(key('+'));
    await t.tap(key('⌫'));
    expect(pressed, ['7', '+', '⌫']);
    expect(t.getSize(key('+')).width, 72);
    expect(t.getSize(key('7')).height, 56);
  });

  testWidgets('long-press on backspace clears', (t) async {
    var clears = 0;
    await t.pumpWidget(host(DsCalculatorKeypad(onKey: (_) {}, onClear: () => clears++)));
    await t.pumpAndSettle();
    await t.longPress(key('⌫'));
    expect(clears, 1);
  });

  testWidgets('the active operator is filled brand', (t) async {
    await t.pumpWidget(host(DsCalculatorKeypad(onKey: (_) {}, activeOperator: '×')));
    await t.pumpAndSettle();
    final ds = t.element(key('×')).ds;
    ShapeDecoration deco(String k) =>
        t
                .widget<AnimatedContainer>(
                  find.descendant(of: key(k), matching: find.byType(AnimatedContainer)),
                )
                .decoration!
            as ShapeDecoration;
    expect(deco('×').color, ds.brand.brandBackgroundPrimary);
    // v14 operator tint #EEF8E0.
    expect(deco('+').color, ds.brand.brandBackgroundSecondary);
    expect(deco('7').color, ds.color.globalBackgroundElevated);
  });

  testWidgets('keys stay hidden until revealed', (t) async {
    await t.pumpWidget(host(DsCalculatorKeypad(onKey: (_) {}, revealed: false)));
    await t.pumpAndSettle();
    final rises = t.widgetList<DsRise>(find.byType(DsRise));
    expect(rises.length, 16);
    expect(rises.every((r) => !r.revealed), isTrue);
  });
}
