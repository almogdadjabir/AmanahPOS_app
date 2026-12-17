import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/features/business/presentation/widgets/home/home_today_card.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(String locale) => MaterialApp(
  theme: AppTheme.light,
  locale: Locale(locale),
  localizationsDelegates: const [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: const Material(child: HomeTodayCard(summary: null)),
);

void main() {
  for (final locale in ['en', 'ar']) {
    testWidgets('empty Home draws no chart ($locale)', (t) async {
      await t.pumpWidget(_app(locale));
      await t.pump();
      expect(find.byType(HourlyBars), findsNothing);
    });

    testWidgets('zero total is not drawn in the disabled color ($locale)', (
      t,
    ) async {
      await t.pumpWidget(_app(locale));
      await t.pump();
      final amount = t.widget<DsAmount>(find.byType(DsAmount));
      final ctx = t.element(find.byType(DsAmount));
      expect(amount.color, ctx.ds.color.globalForegroundPrimary);
      expect(amount.color, isNot(ctx.ds.color.globalForegroundDisabled));
    });
  }
}
