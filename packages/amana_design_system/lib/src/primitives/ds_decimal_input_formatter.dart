import 'package:flutter/services.dart';

/// Keeps a numeric field to what a quantity or an amount can be: digits and
/// one decimal point. Arabic-Indic and Persian digits are converted to ASCII
/// as they are typed (the Arabic keyboard types them), the Arabic decimal
/// separator becomes a dot, and signs, exponents and letters never get in.
class DsDecimalInputFormatter extends TextInputFormatter {
  /// [maxDecimals] 0 = whole numbers only.
  DsDecimalInputFormatter({this.maxDecimals = 2});

  const DsDecimalInputFormatter._(this.maxDecimals);

  /// Whole numbers (days, counts).
  factory DsDecimalInputFormatter.integer() =>
      const DsDecimalInputFormatter._(0);

  final int maxDecimals;

  static const String _arabicIndic = '٠١٢٣٤٥٦٧٨٩';
  static const String _persian = '۰۱۲۳۴۵۶۷۸۹';

  /// ASCII digits and a dot: Arabic / Persian digits converted, `٫` and a
  /// lone `,` read as the decimal point, `٬` grouping removed. Anything else
  /// is left as typed so a validator can refuse it.
  static String normalize(String raw) {
    final b = StringBuffer();
    for (final r in raw.runes) {
      final c = String.fromCharCode(r);
      final a = _arabicIndic.indexOf(c);
      final p = _persian.indexOf(c);
      if (a >= 0) {
        b.write(a);
      } else if (p >= 0) {
        b.write(p);
      } else if (c == '٫') {
        b.write('.');
      } else if (c == '٬' || c == ' ') {
        // grouping carries no value
      } else {
        b.write(c);
      }
    }
    var out = b.toString();
    // A lone comma is a decimal point only with 1-2 digits after it
    // ("12,5"); "1,234" is grouping and loses its comma (never 1.23).
    final m = RegExp(r'^([^,]*),(\d{1,2})$').firstMatch(out);
    if (m != null && !out.contains('.')) {
      out = '${m.group(1)}.${m.group(2)}';
    } else {
      out = out.replaceAll(',', '');
    }
    return out;
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final src = normalize(newValue.text);
    final b = StringBuffer();
    var seenDot = false;
    var decimals = 0;
    for (final ch in src.split('')) {
      final isDigit = ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57;
      if (isDigit) {
        if (seenDot) {
          if (decimals >= maxDecimals) continue;
          decimals++;
        }
        b.write(ch);
      } else if (ch == '.' && maxDecimals > 0 && !seenDot) {
        seenDot = true;
        b.write(ch);
      }
    }
    final text = b.toString();
    if (text == newValue.text) return newValue;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
