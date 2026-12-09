import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host(Widget child) => MaterialApp(
  theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
  home: DsScaleScope.fixed(
    scale: 1,
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('disclosure chip: brand label, caret circle, 36 high, taps', (t) async {
    var taps = 0;
    await t.pumpWidget(host(DsChip.disclosure('Change', onTap: () => taps++)));
    expect(t.getSize(find.byType(DsChip)).height, 36);
    final label = t.widget<Text>(find.text('Change'));
    final ds = t.element(find.byType(DsChip)).ds;
    expect(label.style?.color, ds.brand.brandForegroundPrimary);
    expect(find.byIcon(PhosphorIconsBold.caretDown), findsOneWidget);
    // v14: pale #EEF8E0 circle with dark brand ink.
    final circle = t.widget<Container>(
      find
          .ancestor(of: find.byIcon(PhosphorIconsBold.caretDown), matching: find.byType(Container))
          .first,
    );
    expect((circle.decoration! as BoxDecoration).color, ds.brand.brandBackgroundSecondary);
    expect(
      t.widget<Icon>(find.byIcon(PhosphorIconsBold.caretDown)).color,
      ds.brand.brandForegroundSecondary,
    );
    await t.tap(find.byType(DsChip));
    await t.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('disclosure chip exposes a button to semantics', (t) async {
    final handle = t.ensureSemantics();
    await t.pumpWidget(host(DsChip.disclosure('Change', onTap: () {})));
    expect(
      t.getSemantics(find.byType(DsChip)),
      isSemantics(label: 'Change', isButton: true, hasTapAction: true),
    );
    handle.dispose();
  });
}
