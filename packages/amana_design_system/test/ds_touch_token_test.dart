import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final width in [320.0, 412.0, 800.0]) {
    testWidgets('space.touch scales but never drops under 48 at $width', (t) async {
      late double v;
      late double big;
      await t.pumpWidget(
        MediaQuery(
          data: MediaQueryData(size: Size(width, 800)),
          child: MaterialApp(
            theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
            home: Builder(
              builder: (context) {
                v = context.ds.space.touch();
                big = context.ds.space.touch(80);
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      expect(v, greaterThanOrEqualTo(48));
      expect(big, greaterThanOrEqualTo(v));
    });
  }
}
