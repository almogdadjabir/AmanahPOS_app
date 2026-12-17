import 'package:amana_pos/features/products/presentation/widgets/pack_pricing_section.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? appliedCost;
  String? appliedPrice;

  Future<void> open(
    WidgetTester t, {
    Locale locale = const Locale('en'),
  }) async {
    appliedCost = appliedPrice = null;
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: locale,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: PackPricingSection(
              onApply: (c, p) {
                appliedCost = c;
                appliedPrice = p;
              },
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('shows cost and price per kg and says they are copied', (
    t,
  ) async {
    await open(t);
    final fields = find.byType(EditableText);
    await t.enterText(fields.at(0), '25');
    await t.enterText(fields.at(1), '50000');
    await t.enterText(fields.at(2), '20');
    await t.pump();

    expect(find.text('Cost per kg'), findsOneWidget);
    expect(find.text('Price per kg'), findsOneWidget);
    expect(
      find.textContaining('copied into Cost price and Price'),
      findsOneWidget,
    );
    expect(appliedCost, '2000.00');
    expect(appliedPrice, '2400.00');
  });

  testWidgets('explains what is missing instead of going silent', (t) async {
    await open(t);
    await t.enterText(find.byType(EditableText).at(0), '0');
    await t.pump();
    expect(find.textContaining('above zero'), findsOneWidget);
    expect(appliedPrice, isNull);
  });

  testWidgets('letters and minus signs cannot be typed', (t) async {
    await open(t);
    await t.enterText(find.byType(EditableText).at(0), '-2a5');
    await t.pump();
    expect(find.text('25'), findsOneWidget);
  });

  testWidgets('renders in Arabic without overflow', (t) async {
    await open(t, locale: const Locale('ar'));
    await t.enterText(find.byType(EditableText).at(0), '25');
    await t.enterText(find.byType(EditableText).at(1), '50000');
    await t.pump();
    expect(find.text('التكلفة لكل كيلوغرام'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
