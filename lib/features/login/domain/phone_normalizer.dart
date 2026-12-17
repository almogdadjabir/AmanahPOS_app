import 'package:amana_pos/features/login/domain/login_country.dart';

/// What a typed or pasted phone number means for the selected country.
class PhoneParse {
  const PhoneParse({
    required this.national,
    required this.isValid,
    this.otherCountry,
  });

  /// National significant digits, ASCII, no trunk "0" (9 digits when valid).
  final String national;

  /// A complete number for the selected country.
  final bool isValid;

  /// Set when the text carries another supported country's code. The caller
  /// must NOT switch country on its own: the user chose the selected one.
  final LoginCountry? otherCountry;

  /// What the server receives, e.g. `+249912776979`.
  String e164(LoginCountry country) => '${country.dialCode}$national';
}

/// Arabic-Indic (U+0660..9) and Persian (U+06F0..9) digits to ASCII.
String asciiDigits(String input) {
  final b = StringBuffer();
  for (final r in input.runes) {
    if (r >= 0x0660 && r <= 0x0669) {
      b.writeCharCode(0x30 + r - 0x0660);
    } else if (r >= 0x06F0 && r <= 0x06F9) {
      b.writeCharCode(0x30 + r - 0x06F0);
    } else {
      b.writeCharCode(r);
    }
  }
  return b.toString();
}

const int _nationalLength = 9;

/// One normalisation for every entry path (typed, pasted, Arabic digits,
/// spaces/dashes, `0912…`, `+249912…`, `00249912…`). Never truncates: an
/// over-long number stays over-long and is simply invalid.
PhoneParse parsePhone(String raw, LoginCountry country) {
  final text = asciiDigits(raw).trim();
  final explicitInternational = text.startsWith('+') || text.startsWith('00');
  var digits = text.replaceAll(RegExp(r'\D'), '');
  if (text.startsWith('00') && digits.startsWith('00')) {
    digits = digits.substring(2);
  }

  LoginCountry? other;
  if (explicitInternational) {
    final own = country.dialCode.substring(1);
    if (digits.startsWith(own)) {
      digits = digits.substring(own.length);
    } else {
      for (final c in LoginCountry.values) {
        if (c != country && digits.startsWith(c.dialCode.substring(1))) {
          other = c;
        }
      }
    }
  }

  if (other == null && digits.startsWith('0')) digits = digits.substring(1);
  return PhoneParse(
    national: digits,
    isValid: other == null && digits.length == _nationalLength,
    otherCountry: other,
  );
}
