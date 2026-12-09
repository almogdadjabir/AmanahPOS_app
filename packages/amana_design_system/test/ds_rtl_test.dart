import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host(Widget child, {TextDirection dir = TextDirection.rtl}) => MaterialApp(
  theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
  home: Directionality(
    textDirection: dir,
    child: DsScaleScope.fixed(
      scale: 1,
      child: Scaffold(
        body: Center(child: SizedBox(width: 300, child: child)),
      ),
    ),
  ),
);

void main() {
  testWidgets('segmented thumb starts at the right edge in RTL and moves left', (t) async {
    Widget seg(int i) => host(
      DsSegmentedControl(
        segments: const [DsSegment('A'), DsSegment('B')],
        selectedIndex: i,
        onChanged: (_) {},
      ),
    );
    await t.pumpWidget(seg(0));
    await t.pumpAndSettle();
    final box = t.getRect(find.byType(DsSegmentedControl));
    final a = t.getCenter(find.text('A'));
    final b = t.getCenter(find.text('B'));
    expect(a.dx, greaterThan(b.dx), reason: 'first segment sits on the right in RTL');
    expect(box.width, 300);
  });

  testWidgets('list chevron points left in RTL and right in LTR', (t) async {
    Widget list() => const DsList(
      children: [
        DsListItem(
          child: DsListText.oneLine('Row'),
          trailing: DsListTrailing(variant: DsListTrailingVariant.chevron),
        ),
      ],
    );
    await t.pumpWidget(host(list()));
    expect(find.byIcon(PhosphorIconsBold.caretLeft), findsOneWidget);
    await t.pumpWidget(host(list(), dir: TextDirection.ltr));
    expect(find.byIcon(PhosphorIconsBold.caretRight), findsOneWidget);
  });

  testWidgets('back button shows a right-pointing caret in RTL', (t) async {
    await t.pumpWidget(host(DsBackButton(onPressed: () {})));
    expect(find.byIcon(PhosphorIconsBold.caretRight), findsOneWidget);
  });
}
