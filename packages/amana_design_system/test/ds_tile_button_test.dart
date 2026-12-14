import 'support/load_geist.dart';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void _noop() {}

/// Figma `tiles` on the 402 frame: three FILL tiles of 112.67 with 8pt side
/// padding, so the label gets 96.67.
Widget _row({required double width, required DsTypeScale scale, String label = 'Payment'}) =>
    MediaQuery(
      data: MediaQueryData(size: Size(width, 874)),
      child: MaterialApp(
        theme: dsThemeData(mode: DsThemeMode.light, scale: scale),
        home: DsScaleScope(
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: width,
              child: Builder(
                builder: (context) => Padding(
                  padding: EdgeInsets.symmetric(horizontal: context.ds.space.md),
                  child: Row(
                    spacing: context.ds.space.md,
                    children: [
                      for (final text in [label, 'QR', 'Transfer'])
                        Expanded(
                          child: DsTileButton.secondary(
                            onPressed: _noop,
                            label: text,
                            icon: Icons.abc,
                            expand: true,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

/// A wrapped label would be two line heights tall, which is the failure this
/// guards: it pushes the quick-action row out of Figma's 82pt tile.
double _lineHeight(WidgetTester tester, String label) {
  final text = tester.renderObject<RenderBox>(find.text(label));
  return text.size.height;
}

void main() {
  setUpAll(loadGeist);

  testWidgets('keeps the label on one line at the regular scale', (tester) async {
    await tester.pumpWidget(_row(width: 402, scale: DsTypeScale.regular));

    expect(_lineHeight(tester, 'Payment'), 20);
  });

  testWidgets('keeps the label on one line at the large scale', (tester) async {
    await tester.pumpWidget(_row(width: 402, scale: DsTypeScale.large));

    // 28 is one line of the large callout; 56 would be the wrap this fixes.
    expect(_lineHeight(tester, 'Payment'), 28);
  });

  testWidgets('keeps the label on one line where type stops scaling but the tile does not', (
    tester,
  ) async {
    // Below ~335pt the type clamps at DsMetrics.minScale while the tile keeps
    // narrowing, so the label no longer fits and has to shrink.
    await tester.pumpWidget(_row(width: 320, scale: DsTypeScale.large));

    expect(_lineHeight(tester, 'Payment'), 24);
    expect(tester.takeException(), isNull);
  });

  testWidgets('truncates rather than shrinking a label too long to stay readable', (tester) async {
    await tester.pumpWidget(
      _row(width: 402, scale: DsTypeScale.large, label: 'Utility payments and transfers'),
    );

    final text = tester.widget<Text>(find.text('Utility payments and transfers'));
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(_lineHeight(tester, 'Utility payments and transfers'), 28);
  });

  group('tone', () {
    Widget host(Widget tile) => MaterialApp(
      theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
      home: DsScaleScope(child: Center(child: tile)),
    );

    Color background(WidgetTester tester) {
      final box = tester.widget<Container>(
        find.descendant(of: find.byType(DsTileButton), matching: find.byType(Container)).first,
      );
      return (box.decoration! as ShapeDecoration).color!;
    }

    Color iconColor(WidgetTester tester) => tester.widget<Icon>(find.byIcon(Icons.abc)).color!;

    DsTokens tokens(WidgetTester tester) => tester.element(find.byType(DsTileButton)).ds;

    testWidgets('primary defaults to the brand tone', (tester) async {
      await tester.pumpWidget(
        host(const DsTileButton.primary(onPressed: _noop, label: 'Top up', icon: Icons.abc)),
      );
      final ds = tokens(tester);
      expect(background(tester), ds.brand.brandBackgroundPrimary);
      expect(iconColor(tester), ds.color.globalForegroundOnAccent);
    });

    testWidgets('info tone paints the system info background', (tester) async {
      await tester.pumpWidget(
        host(
          const DsTileButton.primary(
            onPressed: _noop,
            label: 'Unfreeze',
            icon: Icons.abc,
            tone: DsTileTone.info,
          ),
        ),
      );
      final ds = tokens(tester);
      expect(background(tester), ds.color.systemInfoBackgroundPrimary);
      expect(iconColor(tester), ds.color.globalForegroundOnAccent);
    });

    testWidgets('inverse tone paints the inverse background and foreground', (tester) async {
      await tester.pumpWidget(
        host(
          const DsTileButton.primary(
            onPressed: _noop,
            label: 'Reissue',
            icon: Icons.abc,
            tone: DsTileTone.inverse,
          ),
        ),
      );
      final ds = tokens(tester);
      expect(background(tester), ds.color.globalBackgroundInverseBase);
      expect(iconColor(tester), ds.color.globalForegroundInversePrimary);
      expect(
        tester.widget<Text>(find.text('Reissue')).style?.color ??
            DefaultTextStyle.of(tester.element(find.text('Reissue'))).style.color,
        ds.color.globalForegroundInversePrimary,
      );
    });

    testWidgets('secondary is unchanged', (tester) async {
      await tester.pumpWidget(
        host(const DsTileButton.secondary(onPressed: _noop, label: 'Pay', icon: Icons.abc)),
      );
      final ds = tokens(tester);
      expect(background(tester), ds.color.globalBackgroundElevated);
      expect(iconColor(tester), ds.brand.brandBackgroundPrimary);
    });
  });
}
