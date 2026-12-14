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
  testWidgets('sm pill is 32 high, md pill is 40 high', (t) async {
    await t.pumpWidget(
      host(
        const Column(
          children: [
            DsPill('a'),
            DsPill('b', size: DsPillSize.md),
          ],
        ),
      ),
    );
    expect(t.getSize(find.byType(DsPill).first).height, 32);
    expect(t.getSize(find.byType(DsPill).last).height, 40);
  });

  testWidgets('tones colour the label', (t) async {
    await t.pumpWidget(
      host(
        const Column(
          children: [
            DsPill('brand', tone: DsPillTone.brand),
            DsPill('neg', tone: DsPillTone.negative),
          ],
        ),
      ),
    );
    final ds = t.element(find.byType(DsPill).first).ds;
    expect(t.widget<Text>(find.text('brand')).style?.color, ds.brand.brandForegroundSecondary);
    final brandBox = t.widget<Container>(
      find.ancestor(of: find.text('brand'), matching: find.byType(Container)).first,
    );
    expect((brandBox.decoration! as ShapeDecoration).color, ds.brand.brandBackgroundSecondary);
    expect(t.widget<Text>(find.text('neg')).style?.color, ds.color.systemNegativeForegroundPrimary);
  });

  testWidgets('a tappable pill is a button and taps', (t) async {
    final handle = t.ensureSemantics();
    var taps = 0;
    await t.pumpWidget(host(DsPill('Clear', onTap: () => taps++)));
    expect(
      t.getSemantics(find.byType(DsPill)),
      isSemantics(label: 'Clear', isButton: true, hasTapAction: true),
    );
    await t.tap(find.byType(DsPill));
    await t.pumpAndSettle();
    expect(taps, 1);
    handle.dispose();
  });

  testWidgets('surface ring draws a 2 px outer ring when set', (t) async {
    await t.pumpWidget(
      host(
        const DsSurface(
          level: DsSurfaceLevel.elevated,
          ringColor: Color(0xFFFF0000),
          child: SizedBox(width: 10, height: 10),
        ),
      ),
    );
    final box = t.widget<Container>(
      find.descendant(of: find.byType(DsSurface), matching: find.byType(Container)),
    );
    final shadows = (box.decoration! as ShapeDecoration).shadows!;
    expect(shadows.any((s) => s.color == const Color(0xFFFF0000) && s.spreadRadius == 2), isTrue);
  });

  testWidgets('surface without ring keeps no shadow', (t) async {
    await t.pumpWidget(host(const DsSurface(child: SizedBox(width: 10, height: 10))));
    final box = t.widget<Container>(
      find.descendant(of: find.byType(DsSurface), matching: find.byType(Container)),
    );
    expect((box.decoration! as ShapeDecoration).shadows, isNull);
  });

  testWidgets('amount text renders number and currency on one baseline', (t) async {
    await t.pumpWidget(host(const DsAmountText('15 000', currency: 'UZS', size: 34)));
    expect(find.text('15 000'), findsOneWidget);
    expect(find.text('UZS'), findsOneWidget);
    final style = t
        .widget<AnimatedDefaultTextStyle>(
          find.descendant(
            of: find.byType(DsAmountText),
            matching: find.byType(AnimatedDefaultTextStyle),
          ),
        )
        .style;
    expect(style.fontSize, 34);
    expect(style.fontWeight, FontWeight.w700);
  });

  testWidgets('rise starts hidden, reveals after its delay, hides at once on close', (t) async {
    Widget rise(bool open) => host(
      DsRise(
        revealed: open,
        delay: const Duration(milliseconds: 100),
        child: const SizedBox(width: 10, height: 10),
      ),
    );
    double opacity() => t
        .widget<Opacity>(find.descendant(of: find.byType(DsRise), matching: find.byType(Opacity)))
        .opacity;
    await t.pumpWidget(rise(false));
    expect(opacity(), 0);
    await t.pumpWidget(rise(true));
    await t.pump(const Duration(milliseconds: 90));
    expect(opacity(), 0);
    await t.pump(const Duration(milliseconds: 400));
    expect(opacity(), 1);
    await t.pumpWidget(rise(false));
    await t.pump(const Duration(milliseconds: 60));
    expect(opacity(), lessThan(1));
    await t.pumpAndSettle();
    expect(opacity(), 0);
  });

  testWidgets('loading keeps the width, shows a spinner and ignores taps', (t) async {
    var taps = 0;
    await t.pumpWidget(host(DsPill('Max', size: DsPillSize.md, onTap: () => taps++)));
    final w = t.getSize(find.byType(DsPill)).width;
    await t.pumpWidget(
      host(DsPill('Max', size: DsPillSize.md, loading: true, onTap: () => taps++)),
    );
    expect(find.byKey(DsPill.spinnerKey), findsOneWidget);
    expect(t.getSize(find.byType(DsPill)).width, w);
    await t.tap(find.byType(DsPill), warnIfMissed: false);
    await t.pump(const Duration(milliseconds: 300));
    expect(taps, 0);
  });
}
