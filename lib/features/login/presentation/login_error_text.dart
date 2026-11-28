import 'package:amana_pos/features/login/domain/user_error_text.dart';
import 'package:amana_pos/l10n/app_localizations.dart';

/// Localised text for an error held in [LoginState]: a bloc marker becomes
/// the translated fallback, anything else is the server's own message.
String loginErrorText(AppLocalizations tr, String raw) {
  switch (raw) {
    case LoginErrorKey.invalidPhone:
      return tr.enterValidPhoneNumber;
    case LoginErrorKey.enterPassword:
      return tr.loginEnterPassword;
    case LoginErrorKey.invalidCredentials:
      return tr.loginInvalidCredentials;
    case LoginErrorKey.invalidCode:
      return tr.otpInvalidCode;
    case LoginErrorKey.resendFailed:
      return tr.otpResendFailed;
    case LoginErrorKey.generic:
      return tr.errorGenericTryAgain;
  }
  return raw;
}
