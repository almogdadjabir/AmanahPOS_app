import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child, double width) => MediaQuery(
  data: MediaQueryData(size: Size(width, 800)),
  child: MaterialApp(
    theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
    builder: (context, app) => Directionality(textDirection: TextDirection.ltr, child: app!),
    home: Material(
      type: MaterialType.transparency,
      child: Center(child: child),
    ),
  ),
);

void main() {
  setUp(DsBackdropPerformance.resetForTest);

  for (final width in [320.0, 360.0, 412.0]) {
    testWidgets('icon-only md button is at least 48x48 at $width dp', (tester) async {
      await tester.pumpWidget(
        _host(
          DsButton.neutral(
            onPressed: () {},
            icon: PhosphorIconsRegular.bell,
            semanticLabel: 'bell',
            size: DsButtonSize.md,
            minTouchTarget: true,
          ),
          width,
        ),
      );
      final size = tester.getSize(find.byType(DsButton));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    });
  }

  testWidgets('default icon-only md button keeps its 44 layout', (tester) async {
    await tester.pumpWidget(
      _host(
        DsButton.neutral(
          onPressed: () {},
          icon: PhosphorIconsRegular.bell,
          semanticLabel: 'bell',
          size: DsButtonSize.md,
        ),
        402,
      ),
    );
    expect(tester.getSize(find.byType(DsButton)), const Size(44, 44));
  });
}
