// The unlock screen (Figma 4648:133637) shows the mark as illustration, with
// the same gloss the alert art uses — not the flat mark that sits on a card.

import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(
  theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
  home: DsScaleScope.fixed(
    scale: 1,
    child: Scaffold(body: Center(child: child)),
  ),
);

String _asset(WidgetTester tester) =>
    (tester.widget<SvgPicture>(find.byType(SvgPicture)).bytesLoader as SvgAssetLoader).assetName;

void main() {
  testWidgets('the art variant fills a 72pt slot with the glossy mark', (tester) async {
    await tester.pumpWidget(_host(const DsLogoMark.art()));

    expect(_asset(tester), 'assets/icons/amana_mark.svg');
    expect(tester.getSize(find.byType(DsLogoMark)), const Size(72, 72));
  });

  testWidgets('the glyph variant tints the flat mark in one solid colour', (tester) async {
    await tester.pumpWidget(_host(const DsLogoMark.glyph(size: 12, color: Color(0xFFFFFFFF))));

    final svg = tester.widget<SvgPicture>(find.byType(SvgPicture));
    expect(_asset(tester), 'assets/icons/amana_mark.svg');
    expect(svg.colorFilter, const ColorFilter.mode(Color(0xFFFFFFFF), BlendMode.srcIn));
    expect(tester.getSize(find.byType(DsLogoMark)).height, 12);
    expect(find.byType(DecoratedBox), findsNothing, reason: 'no card behind the glyph');
  });

  testWidgets('the art variant stays untinted', (tester) async {
    await tester.pumpWidget(_host(const DsLogoMark.art()));
    expect(tester.widget<SvgPicture>(find.byType(SvgPicture)).colorFilter, isNull);
  });

  testWidgets('the default variant keeps the flat mark on its card', (tester) async {
    await tester.pumpWidget(_host(const DsLogoMark()));

    expect(_asset(tester), 'assets/icons/amana_mark.svg');
    expect(tester.getSize(find.byType(DsLogoMark)), const Size(100, 100));
    expect(find.byType(DecoratedBox), findsWidgets);
  });
}
