import 'dart:math' as math;

import 'package:amana_pos/features/login/domain/login_country.dart';
import 'package:flutter/services.dart';

/// "912 345 678": digits only, capped at the national length, grouped in
/// threes for reading. The caret keeps its place among the digits.
class PhoneGroupFormatter extends TextInputFormatter {
  const PhoneGroupFormatter();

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
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    digits = digits.substring(
      0,
      math.min(digits.length, phoneMaxLength(digits)),
    );

    final caret = newValue.selection.baseOffset.clamp(0, newValue.text.length);
    final digitsBeforeCaret = newValue.text
        .substring(0, caret)
        .replaceAll(RegExp(r'\D'), '')
        .length
        .clamp(0, digits.length);

    final text = group(digits);
    var offset = 0;
    var seen = 0;
    while (offset < text.length && seen < digitsBeforeCaret) {
      if (text[offset] != ' ') seen++;
      offset++;
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
