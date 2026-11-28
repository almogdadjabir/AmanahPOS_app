import 'package:amana_pos/features/login/domain/user_error_text.dart';
import 'package:amana_pos/features/login/presentation/login_error_text.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final locale in const [Locale('en'), Locale('ar')]) {
    test('markers become localised copy in ${locale.languageCode}', () async {
      final tr = await AppLocalizations.delegate.load(locale);
      for (final key in const [
        LoginErrorKey.invalidPhone,
        LoginErrorKey.enterPassword,
        LoginErrorKey.invalidCredentials,
        LoginErrorKey.invalidCode,
        LoginErrorKey.resendFailed,
        LoginErrorKey.generic,
      ]) {
        final text = loginErrorText(tr, key);
        expect(text, isNot(startsWith('@')));
        expect(text, isNotEmpty);
      }
      expect(loginErrorText(tr, 'Server says no'), 'Server says no');
    });
  }
}
