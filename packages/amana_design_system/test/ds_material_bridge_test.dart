import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('carries DsTheme so context.ds works', () {
    final theme = dsThemeData(mode: DsThemeMode.dark, scale: DsTypeScale.large);
    final ds = theme.extension<DsTheme>()!;
    expect(ds.mode, DsThemeMode.dark);
    expect(ds.scale, DsTypeScale.large);
  });

  test('scaffold and surface colours come from tokens', () {
    final theme = dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular);
    expect(theme.scaffoldBackgroundColor, DsColors.light.globalBackgroundBase);
    expect(theme.colorScheme.surface, DsColors.light.globalBackgroundBase);
    expect(theme.colorScheme.onSurface, DsColors.light.globalForegroundPrimary);
    expect(theme.colorScheme.error, DsColors.light.systemNegativeForegroundPrimary);
  });

  test('brand drives the colour scheme primary', () {
    final theme = dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular);
    expect(theme.colorScheme.primary, DsColors.light.accentAmanaBackgroundPrimary);
  });

  test('font family and text theme come from tokens', () {
    final theme = dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular);
    expect(theme.textTheme.bodyLarge!.fontSize, 17);
    expect(theme.textTheme.bodyLarge!.fontFamily, DsFont.family);
    expect(theme.textTheme.titleLarge!.fontSize, 22);
  });

  test('dark mode reports a dark brightness so system chrome adapts', () {
    expect(
      dsThemeData(mode: DsThemeMode.dark, scale: DsTypeScale.regular).brightness,
      Brightness.dark,
    );
    expect(
      dsThemeData(mode: DsThemeMode.darkHc, scale: DsTypeScale.regular).brightness,
      Brightness.dark,
    );
    expect(
      dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular).brightness,
      Brightness.light,
    );
  });

  testWidgets('an unmigrated Material widget picks up token colours', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
        home: const Scaffold(body: Text('x')),
      ),
    );
    final scaffold = tester.widget<Material>(find.byType(Material).first);
    expect(scaffold.color, DsColors.light.globalBackgroundBase);
  });
}
