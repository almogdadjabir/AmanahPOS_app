/// Turns the error string a repository returns into text safe to show.
///
/// `RequestHandler` appends a support line ("\n(CODE · request-id)") to the
/// server message. That line is for logs and bug reports, never for the
/// person using the app, so UI code strips it with [userErrorText].
final RegExp _supportLine = RegExp(
  r'\s*\n\s*\((?:[A-Za-z][A-Za-z0-9_]*|HTTP \d+)(?:\s*·\s*[^)\n]*)?\)\s*$',
);

/// Server message without the trailing support line; null when nothing
/// readable is left (the caller then shows its localised fallback).
String? userErrorText(String? raw) {
  if (raw == null) return null;
  final clean = raw.replaceFirst(_supportLine, '').trim();
  return clean.isEmpty ? null : clean;
}

/// Markers the blocs put in state when the failure has no server text. The
/// screens swap them for localised copy (blocs have no BuildContext).
class LoginErrorKey {
  LoginErrorKey._();
  static const invalidPhone = '@login.invalidPhone';
  static const wrongCountry = '@login.wrongCountry';
  static const enterPassword = '@login.enterPassword';
  static const invalidCredentials = '@login.invalidCredentials';
  static const invalidCode = '@login.invalidCode';
  static const resendFailed = '@login.resendFailed';
  static const generic = '@login.generic';
}
