import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<SemanticsData> pump(WidgetTester t, {required bool exclude}) async {
    await t.pumpWidget(
      MaterialApp(
        home: Semantics(
          container: true,
          child: DsPressable(
            key: const ValueKey('p'),
            onPressed: () {},
            excludeFromSemantics: exclude,
            child: const SizedBox(width: 80, height: 80),
          ),
        ),
      ),
    );
    return t.getSemantics(find.byKey(const ValueKey('p'))).getSemanticsData();
  }

  testWidgets('a pressable exposes its tap by default', (t) async {
    final handle = t.ensureSemantics();
    expect((await pump(t, exclude: false)).hasAction(SemanticsAction.tap), isTrue);
    handle.dispose();
  });

  testWidgets('excludeFromSemantics keeps the tap out of the tree but still fires', (t) async {
    final handle = t.ensureSemantics();
    var taps = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Center(
          child: DsPressable(
            key: const ValueKey('p'),
            onPressed: () => taps++,
            excludeFromSemantics: true,
            child: const SizedBox(width: 80, height: 80),
          ),
        ),
      ),
    );
    expect(
      t
          .getSemantics(find.byKey(const ValueKey('p')))
          .getSemanticsData()
          .hasAction(SemanticsAction.tap),
      isFalse,
    );
    await t.tap(find.byKey(const ValueKey('p')));
    expect(taps, 1);
    handle.dispose();
  });
}
