import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget row(String title, bool selected, VoidCallback onTap) => DsListItem(
    onTap: onTap,
    trailing: DsListTrailing(variant: DsListTrailingVariant.checkmark, selected: selected),
    child: DsListText.oneLine(title),
  );

  testWidgets('ticks only the chosen row and the whole row picks', (t) async {
    final semantics = t.ensureSemantics();
    var picked = '';
    await t.pumpWidget(
      MaterialApp(
        theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
        home: Scaffold(
          body: DsList(
            hasBackground: true,
            children: [
              row('English', true, () => picked = 'en'),
              row('Arabic', false, () => picked = 'ar'),
            ],
          ),
        ),
      ),
    );

    expect(find.byIcon(PhosphorIconsBold.check), findsOneWidget);
    expect(
      t.getSemantics(find.text('English')),
      isSemantics(isSelected: true, isInMutuallyExclusiveGroup: true),
    );
    expect(
      t.getSemantics(find.text('Arabic')),
      isSemantics(isSelected: false, isInMutuallyExclusiveGroup: true),
    );
    await t.tap(find.text('Arabic'));
    expect(picked, 'ar');
    semantics.dispose();
  });
}
