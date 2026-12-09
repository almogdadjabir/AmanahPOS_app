import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host({
  required DsThemeMode mode,
  required DsTypeScale scale,
  DsBrand? brand,
  required void Function(BuildContext) onBuild,
}) {
  Widget child = Builder(
    builder: (context) {
      onBuild(context);
      return const SizedBox.shrink();
    },
  );
  if (brand != null) child = DsBrandScope(brand: brand, child: child);

  return MaterialApp(
    theme: ThemeData(
      extensions: [DsTheme(mode: mode, scale: scale)],
    ),
    // Pinned so these assert the reference token values, not viewport-scaled ones.
    home: DsScaleScope.fixed(scale: 1, child: child),
  );
}

void main() {
  testWidgets('resolves semantic colour for the active mode', (tester) async {
    late Color light;
    await tester.pumpWidget(
      host(
        mode: DsThemeMode.light,
        scale: DsTypeScale.regular,
        onBuild: (c) => light = c.ds.color.globalForegroundPrimary,
      ),
    );

    late Color dark;
    await tester.pumpWidget(
      host(
        mode: DsThemeMode.dark,
        scale: DsTypeScale.regular,
        onBuild: (c) => dark = c.ds.color.globalForegroundPrimary,
      ),
    );
    await tester.pumpAndSettle();

    expect(light, isNot(dark));
    expect(light, DsColors.light.globalForegroundPrimary);
    expect(dark, DsColors.dark.globalForegroundPrimary);
  });

  testWidgets('text style follows the type scale', (tester) async {
    late TextStyle regular;
    await tester.pumpWidget(
      host(
        mode: DsThemeMode.light,
        scale: DsTypeScale.regular,
        onBuild: (c) => regular = c.ds.text.body,
      ),
    );
    late TextStyle large;
    await tester.pumpWidget(
      host(
        mode: DsThemeMode.light,
        scale: DsTypeScale.large,
        onBuild: (c) => large = c.ds.text.body,
      ),
    );
    await tester.pumpAndSettle();

    expect(regular.fontSize, 17);
    expect(large.fontSize, 23);
    expect(regular.leadingDistribution, TextLeadingDistribution.even);
  });

  testWidgets('brand defaults to Amana teal and follows the mode', (tester) async {
    late Color light;
    await tester.pumpWidget(
      host(
        mode: DsThemeMode.light,
        scale: DsTypeScale.regular,
        onBuild: (c) => light = c.ds.brand.brandBackgroundPrimary,
      ),
    );
    expect(light, DsColors.light.accentAmanaBackgroundPrimary);
    expect(light, const Color(0xFF0F766E));

    late Color dark;
    await tester.pumpWidget(
      host(
        mode: DsThemeMode.dark,
        scale: DsTypeScale.regular,
        brand: DsBrand.amana,
        onBuild: (c) => dark = c.ds.brand.brandBackgroundPrimary,
      ),
    );
    await tester.pumpAndSettle();
    expect(dark, DsColors.dark.accentAmanaBackgroundPrimary);
  });

  test('lerp keeps the target theme rather than interpolating token sets', () {
    const a = DsTheme(mode: DsThemeMode.light, scale: DsTypeScale.regular);
    const b = DsTheme(mode: DsThemeMode.dark, scale: DsTypeScale.large);
    expect(a.lerp(b, 1).mode, DsThemeMode.dark);
    expect(a.lerp(b, 0).mode, DsThemeMode.light);
  });

  test('dark modes pick the lower-GRAD tables; light keeps the originals', () {
    DsTextStyles text(DsThemeMode mode, DsTypeScale scale) =>
        DsTheme(mode: mode, scale: scale).text;
    for (final mode in [DsThemeMode.dark, DsThemeMode.darkHc]) {
      expect(identical(text(mode, DsTypeScale.regular), DsTextStyles.regularDark), isTrue);
      expect(identical(text(mode, DsTypeScale.large), DsTextStyles.largeDark), isTrue);
    }
    for (final mode in [DsThemeMode.light, DsThemeMode.lightHc]) {
      expect(identical(text(mode, DsTypeScale.regular), DsTextStyles.regular), isTrue);
      expect(identical(text(mode, DsTypeScale.large), DsTextStyles.large), isTrue);
    }
    expect(DsTextStyles.regularDark.body.fontWeight, FontWeight.w400);
  });
}
