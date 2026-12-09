import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Renders real primitives across the scale range so overflow shows up here
/// rather than on a device. The goldens are pinned to scale 1, so without this
/// nothing exercises the scaling path against an actual widget tree.
void main() {
  const widths = <double>[320, 360, 402, 430, 540];

  Widget host(Widget child, DsTypeScale scale) => MaterialApp(
    theme: dsThemeData(mode: DsThemeMode.light, scale: scale),
    home: DsScaleScope(
      child: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );

  Widget sample() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const DsText.largeTitle('Welcome to Baraka'),
      const DsText.title3('Your official state benefits card and app — in one place'),
      const DsText.body('Check your eligibility and get payments straight to your card'),
      DsButton.primary(onPressed: () {}, label: 'Continue'),
      DsButton.secondary(onPressed: () {}, label: 'Log in'),
      const DsSegmentedControl(
        segments: [DsSegment('Light'), DsSegment('Dark'), DsSegment('System')],
        selectedIndex: 0,
      ),
      DsList(
        hasBackground: true,
        hasDivider: true,
        children: [
          DsListItem(
            onTap: () {},
            child: const DsListText.twoLine(
              'Larger Text',
              twoLineType: DsListTextTwoLineType.labelText,
              subtitle: 'Easier to read',
            ),
            trailing: const DsListTrailing(variant: DsListTrailingVariant.switchControl),
          ),
          DsListItem(
            onTap: () {},
            child: const DsListText.oneLine('English Language'),
            trailing: const DsListTrailing(variant: DsListTrailingVariant.radio),
          ),
        ],
      ),
      const DsPagination.steps(count: 3, index: 1),
    ],
  );

  for (final width in widths) {
    for (final typeScale in DsTypeScale.values) {
      testWidgets('primitives lay out at ${width}pt / $typeScale', (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(host(sample(), typeScale));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('type actually scales with the viewport', (tester) async {
    Future<double> bodySizeAt(double width) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      late double size;
      await tester.pumpWidget(
        MaterialApp(
          theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
          home: DsScaleScope(
            child: Builder(
              builder: (context) {
                size = context.ds.text.body.fontSize!;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      return size;
    }

    addTearDown(tester.view.reset);
    final narrow = await bodySizeAt(360);
    final base = await bodySizeAt(DsMetrics.baseWidth);
    final wide = await bodySizeAt(430);

    expect(base, DsTextStyles.regular.body.fontSize);
    expect(narrow, lessThan(base));
    expect(wide, greaterThan(base));
  });
}
