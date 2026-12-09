import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(
  theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
  home: DsScaleScope(child: Scaffold(body: child)),
);

void main() {
  testWidgets('empty shows only the label and the regular icon', (tester) async {
    await tester.pumpWidget(
      _host(
        DsDropdown(
          label: 'Region',
          icon: PhosphorIconsRegular.mapPin,
          selectedIcon: PhosphorIconsFill.mapPin,
          onTap: () {},
        ),
      ),
    );
    expect(find.text('Region'), findsOneWidget);
    expect(find.byIcon(PhosphorIconsRegular.mapPin), findsOneWidget);
    expect(find.byIcon(PhosphorIconsFill.mapPin), findsNothing);
    expect(find.byIcon(PhosphorIconsBold.caretDown), findsOneWidget);
  });

  testWidgets('a value shows label + value and the selected icon', (tester) async {
    await tester.pumpWidget(
      _host(
        DsDropdown(
          label: 'Region',
          value: 'Tashkent',
          icon: PhosphorIconsRegular.mapPin,
          selectedIcon: PhosphorIconsFill.mapPin,
          onTap: () {},
        ),
      ),
    );
    expect(find.text('Region'), findsOneWidget);
    expect(find.text('Tashkent'), findsOneWidget);
    expect(find.byIcon(PhosphorIconsFill.mapPin), findsOneWidget);
  });

  testWidgets('tap fires onTap; errorText renders', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(DsDropdown(label: 'PSE', errorText: 'Required', onTap: () => taps++)),
    );
    await tester.tap(find.byType(DsDropdown));
    expect(taps, 1);
    expect(find.text('Required'), findsOneWidget);
  });
}
