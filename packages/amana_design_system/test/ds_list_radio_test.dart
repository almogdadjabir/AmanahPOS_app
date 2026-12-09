import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<BoxDecoration> radio(WidgetTester tester, {required bool selected}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
        home: Scaffold(
          body: DsBrandScope(
            brand: DsBrand.amana,
            child: DsListTrailing(variant: DsListTrailingVariant.radio, selected: selected),
          ),
        ),
      ),
    );

    return tester
        .widgetList<Container>(
          find.descendant(of: find.byType(DsListTrailing), matching: find.byType(Container)),
        )
        .map((container) => container.decoration)
        .whereType<BoxDecoration>()
        .single;
  }

  testWidgets(
    'the radio follows the Figma _radio: a thin brand ring off, a white centre in an 8 ring on',
    (tester) async {
      final off = await radio(tester, selected: false);
      final ds = tester.element(find.byType(DsListTrailing)).ds;
      expect((off.border! as Border).top.width, 1.5);
      expect((off.border! as Border).top.color, ds.brand.brandBackgroundPrimary);
      expect(off.color, isNull);

      final on = await radio(tester, selected: true);
      expect((on.border! as Border).top.width, 8);
      expect((on.border! as Border).top.color, ds.brand.brandBackgroundPrimary);
      expect(on.color, ds.color.globalBackgroundElevated);
    },
  );
}
