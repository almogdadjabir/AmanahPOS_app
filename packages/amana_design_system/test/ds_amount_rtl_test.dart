import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, TextDirection direction, Widget child) =>
    tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          extensions: const [
            DsTheme(mode: DsThemeMode.light, scale: DsTypeScale.regular),
          ],
        ),
        home: Directionality(
          textDirection: direction,
          child: Center(child: SizedBox(width: 400, child: child)),
        ),
      ),
    );

/// Left edge on screen of [part] inside the paragraph that holds [unit].
double _x(WidgetTester tester, String unit, String part) {
  final p = tester.renderObject<RenderParagraph>(
    find.textContaining(unit, findRichText: true).first,
  );
  final start = p.text.toPlainText().indexOf(part);
  final box = p.getBoxesForSelection(
    TextSelection(baseOffset: start, extentOffset: start + part.length),
  );
  return p.localToGlobal(Offset(box.first.left, 0)).dx;
}

void main() {
  for (final singleLine in [false, true]) {
    testWidgets('Arabic puts the unit left of the number (singleLine: '
        '$singleLine)', (tester) async {
      await _pump(
        tester,
        TextDirection.rtl,
        DsAmount(value: '100', unit: 'ج.س', singleLine: singleLine),
      );
      expect(_x(tester, 'ج.س', 'ج.س'), lessThan(_x(tester, 'ج.س', '100')));
    });
  }

  testWidgets('English keeps the unit right of the number', (tester) async {
    await _pump(
      tester,
      TextDirection.ltr,
      const DsAmount(value: '100', unit: 'SDG'),
    );
    expect(_x(tester, 'SDG', '100'), lessThan(_x(tester, 'SDG', 'SDG')));
  });

  testWidgets('a minus sign stays in front of its digits in Arabic', (
    tester,
  ) async {
    await _pump(
      tester,
      TextDirection.rtl,
      const DsAmount(value: '−250', unit: 'ج.س'),
    );
    expect(_x(tester, 'ج.س', '−'), lessThan(_x(tester, 'ج.س', '250')));
    expect(_x(tester, 'ج.س', 'ج.س'), lessThan(_x(tester, 'ج.س', '−')));
  });
}
