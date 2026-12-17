import 'package:amana_pos/features/login/domain/login_country.dart';
import 'package:amana_pos/features/login/domain/phone_normalizer.dart';
import 'package:flutter/services.dart';

/// "912 345 678": ASCII digits grouped in threes for reading. Handles Arabic
/// and Persian digits, spaces/dashes and pasted `+249…` / `00249…` forms of
/// the SELECTED country. It never drops a meaningful digit: a number that is
/// too long stays visible (and is flagged invalid) instead of being cut.
/// A number carrying another supported country's code is left as typed with
/// its `+`, so the screen can say so; the country is never switched here.
class PhoneGroupFormatter extends TextInputFormatter {
  const PhoneGroupFormatter(this.country);

  final LoginCountry Function() country;

  /// Hard stop for runaway input (E.164 allows 15 digits).
  static const int maxDigits = 15;

  static String group(String digits) {
    final b = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && i % 3 == 0 && i < 9) b.write(' ');
      b.write(digits[i]);
    }
    return b.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = asciiDigits(newValue.text);
    final parsed = parsePhone(raw, country());

    String shown;
    if (parsed.otherCountry != null) {
      final all = raw.replaceAll(RegExp(r'\D'), '');
      shown = '+${all.length > maxDigits ? all.substring(0, maxDigits) : all}';
    } else {
      // Keep a typed trunk 0 visible; only the server form drops it.
      final typedZero =
          !raw.trimLeft().startsWith('+') &&
          !raw.trimLeft().startsWith('00') &&
          raw.replaceAll(RegExp(r'\D'), '').startsWith('0');
      var national = parsed.national;
      if (national.length > maxDigits) {
        national = national.substring(0, maxDigits);
      }
      shown = '${typedZero ? '0' : ''}${group(national)}';
    }

    final caret = newValue.selection.baseOffset.clamp(0, newValue.text.length);
    final digitsBeforeCaret = asciiDigits(
      newValue.text.substring(0, caret),
    ).replaceAll(RegExp(r'\D'), '').length;
    var offset = 0;
    var seen = 0;
    while (offset < shown.length && seen < digitsBeforeCaret) {
      if (RegExp(r'\d').hasMatch(shown[offset])) seen++;
      offset++;
    }
    return TextEditingValue(
      text: shown,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
