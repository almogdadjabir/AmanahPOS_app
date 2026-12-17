import 'package:intl/intl.dart';

class AppFormat {
  AppFormat._();

  static final NumberFormat _whole = NumberFormat.decimalPattern('en_US')
    ..maximumFractionDigits = 0;
  static final NumberFormat _fraction = NumberFormat('#,##0.00', 'en_US');

  /// The one money policy: whole amounts show no decimals ("2,200"), amounts
  /// with cents always show two ("175.31", "1,597.60"). Never rounds cents
  /// away. Pair with `currencyLabel` in the UI.
  static String money(num value) {
    if (!value.isFinite) return '0';
    final cents = (value * 100).round();
    return cents % 100 == 0
        ? _whole.format(cents ~/ 100)
        : _fraction.format(cents / 100);
  }

  /// Returns "12 Jun 2026 14:30" — used on printed receipts.
  static final DateFormat _receiptDate = DateFormat(
    'd MMM yyyy HH:mm',
    'en_US',
  );

  static String receiptDate(DateTime date) => _receiptDate.format(date);

  /// "ABC" → "AB" — used as image placeholder fallback.
  static String initials(String text, {int max = 2}) {
    final parts = text.trim().split(RegExp(r'\s+'));
    final letters = parts.map((p) => p.isEmpty ? '' : p[0]).join();
    return letters
        .substring(0, letters.length < max ? letters.length : max)
        .toUpperCase();
  }
}
