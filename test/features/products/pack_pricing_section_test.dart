import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/features/products/presentation/widgets/pack_pricing_section.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('50 kg, 150000, 20% applies 3000.00 / 3600.00', (tester) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    String? cost;
    String? price;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
        home: Scaffold(
          body: SingleChildScrollView(
            child: PackPricingSection(
              onApply: (c, p) {
                cost = c;
                price = p;
              },
            ),
          ),
        ),
      ),
    );
    final fields = find.byType(EditableText);
    await tester.enterText(fields.at(0), '50');
    await tester.enterText(fields.at(1), '150000');
    await tester.enterText(fields.at(2), '20');
    await tester.pump();
    expect(cost, '3000.00');
    expect(price, '3600.00');
    expect(find.text('3,600'), findsWidgets);
    expect(find.text('Half a kg'), findsOneWidget);
  });
}
