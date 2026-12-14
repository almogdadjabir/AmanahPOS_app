import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('elevatedFill never equals the sheet colour, in any mode', () {
    for (final mode in DsThemeMode.values) {
      final colors = switch (mode) {
        DsThemeMode.light => DsColors.light,
        DsThemeMode.dark => DsColors.dark,
        DsThemeMode.lightHc => DsColors.lightHc,
        DsThemeMode.darkHc => DsColors.darkHc,
      };
      expect(DsLayers(mode).elevatedFill, isNot(colors.globalBackgroundElevated), reason: '$mode');
    }
  });

  test('dark elevated fill is lighter than the sheet (depth by fill, not shadow)', () {
    final dark = DsLayers(DsThemeMode.dark);
    expect(
      HSLColor.fromColor(dark.elevatedFill).lightness,
      greaterThan(HSLColor.fromColor(DsColors.dark.globalBackgroundElevated).lightness),
    );
  });

  test('shadows are black only, and absent in dark', () {
    expect(DsLayers(DsThemeMode.dark).floating, isEmpty);
    for (final s in DsLayers(DsThemeMode.light).floating) {
      expect(s.color.toARGB32() & 0x00FFFFFF, 0);
      expect(s.color.a, lessThanOrEqualTo(0.12));
    }
    expect(DsEffects.shadowDefault(const Color(0xFF999999)), isEmpty);
  });

  test('pill radii become stadiums, others stay squircles', () {
    expect(DsShape.adaptive(borderRadius: BorderRadius.circular(80)), isA<StadiumBorder>());
    expect(
      DsShape.adaptive(borderRadius: BorderRadius.circular(20)),
      isA<RoundedSuperellipseBorder>(),
    );
  });

  test('concentric radius = outer - inset, never negative', () {
    expect(DsShape.concentric(32, 12), 20);
    expect(DsShape.concentric(8, 12), 0);
  });

  testWidgets('DsClip uses a superellipse clip for corners, rrect for pills', (t) async {
    await t.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          children: [
            DsClip(borderRadius: BorderRadius.circular(16), child: const SizedBox(height: 10)),
            DsClip(borderRadius: BorderRadius.circular(80), child: const SizedBox(height: 10)),
          ],
        ),
      ),
    );
    expect(find.byType(ClipRSuperellipse), findsOneWidget);
    expect(find.byType(ClipRRect), findsOneWidget);
  });
}
