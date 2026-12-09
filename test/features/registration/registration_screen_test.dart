import 'package:amana_pos/features/registration/presentation/registration_screen.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final entry in const {'en': 'Registration', 'ar': 'التسجيل'}.entries) {
    testWidgets('title is localised (${entry.key})', (t) async {
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          locale: Locale(entry.key),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: const RegistrationScreen(),
        ),
      );
      expect(find.text(entry.value), findsWidgets);
      expect(find.text('Registration Screen'), findsNothing);
    });
  }
}
