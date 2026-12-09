import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The list container in the design is a white card on a white surface — the
/// only thing separating them is the corner radius and the drop shadow. Without
/// the shadow the container is invisible, which is exactly how it shipped.
void main() {
  Widget host(Widget child) => MaterialApp(
    theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
    home: DsScaleScope.fixed(
      scale: 1,
      child: Scaffold(body: SizedBox(width: 402, child: child)),
    ),
  );

  BoxDecoration decorationOf(WidgetTester tester) {
    final container = tester
        .widgetList<Container>(
          find.descendant(of: find.byType(DsList), matching: find.byType(Container)),
        )
        .firstWhere(
          (c) => c.decoration is BoxDecoration && (c.decoration as BoxDecoration).boxShadow != null,
        );
    return container.decoration! as BoxDecoration;
  }

  testWidgets('hasBackground draws the Figma card: radius 32 plus the lift', (tester) async {
    await tester.pumpWidget(
      host(
        const DsList(
          hasBackground: true,
          children: [DsListItem(child: DsListText.oneLine('My Cards'))],
        ),
      ),
    );

    final d = decorationOf(tester);

    // Figma Body: cornerRadius 32.
    expect(d.borderRadius, BorderRadius.circular(32));

    // Figma DROP_SHADOW: offset (0,6), blur 16, spread -4, #999999 @ 20%.
    final shadow = d.boxShadow!.single;
    expect(shadow.offset, const Offset(0, 6));
    expect(shadow.blurRadius, 16);
    expect(shadow.spreadRadius, -4);
    expect(shadow.color, const Color(0x33999999));
  });

  testWidgets('without hasBackground there is no card at all', (tester) async {
    await tester.pumpWidget(
      host(const DsList(children: [DsListItem(child: DsListText.oneLine('My Cards'))])),
    );
    final shadowed = tester
        .widgetList<Container>(
          find.descendant(of: find.byType(DsList), matching: find.byType(Container)),
        )
        .where(
          (c) => c.decoration is BoxDecoration && (c.decoration as BoxDecoration).boxShadow != null,
        );
    expect(shadowed, isEmpty);
  });

  testWidgets('a one-line title stays on one line unless it opts into a second', (tester) async {
    const label = 'Save passenger data for future trips';
    Text title() => tester.widget<Text>(find.text(label));

    await tester.pumpWidget(
      host(const DsList(children: [DsListItem(child: DsListText.oneLine(label))])),
    );
    final single = tester.getSize(find.text(label)).height;
    expect(title().maxLines, 1);

    await tester.pumpWidget(
      host(
        const DsList(children: [DsListItem(child: DsListText.oneLine(label, titleMaxLines: 2))]),
      ),
    );
    expect(title().maxLines, 2);
    expect(tester.getSize(find.text(label)).height, closeTo(single * 2, 0.01));
  });
}
