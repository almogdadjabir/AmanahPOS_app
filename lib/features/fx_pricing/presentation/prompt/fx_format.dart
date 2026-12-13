import 'package:decimal/decimal.dart';
import 'package:flutter/services.dart';

/// Number text for the dollar-pricing screens. Digits stay Western and the
/// separators are commas, like every other money figure in the app.
class FxFormat {
  const FxFormat._();

  /// `6831000.00` -> `6,831,000`; `12.50` -> `12.50`.
  static String money(Decimal v) {
    final s = v.toString();
    final neg = s.startsWith('-');
    final body = neg ? s.substring(1) : s;
    final parts = body.split('.');
    final frac = parts.length > 1
        ? parts[1].replaceFirst(RegExp(r'0+$'), '')
        : '';
    final out = group(parts[0]) + (frac.isEmpty ? '' : '.$frac');
    return neg ? '-$out' : out;
  }

  /// Groups the integer digits of [digits] in threes.
  static String group(String digits) {
    final b = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) b.write(',');
      b.write(digits[i]);
    }
    return b.toString();
  }

  /// `1,234.5` -> `1234.5`.
  static String plain(String s) => s.replaceAll(',', '').trim();

  /// Percent change from [from] to [to] with one decimal: `10.0`.
  static String pct(Decimal from, Decimal to) {
    if (from == Decimal.zero) return '0.0';
    final change = ((to - from) / from).toDecimal(scaleOnInfinitePrecision: 6);
    return (change * Decimal.fromInt(100))
        .abs()
        .round(scale: 1)
        .toStringAsFixed(1);
  }
}

/// Keeps a rate field to digits and one dot, up to 6 decimals, and shows the
/// integer part with thousands separators.
class FxRateFormatter extends TextInputFormatter {
  const FxRateFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var t = newValue.text.replaceAll(RegExp(r'[^0-9.]'), '');
    final dot = t.indexOf('.');
    String intPart;
    String? frac;
    if (dot < 0) {
      intPart = t;
    } else {
      intPart = t.substring(0, dot);
      frac = t.substring(dot + 1).replaceAll('.', '');
      if (frac.length > 6) frac = frac.substring(0, 6);
    }
    if (intPart.length > 14) intPart = intPart.substring(0, 14);
    final text = FxFormat.group(intPart) + (frac == null ? '' : '.$frac');
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
