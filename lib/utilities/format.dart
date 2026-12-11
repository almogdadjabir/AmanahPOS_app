import 'package:intl/intl.dart';

class AppFormat {
  AppFormat._();

  static final NumberFormat _money = NumberFormat.decimalPattern('en_US')
    ..maximumFractionDigits = 0;

  /// Returns "2,200" — pair with `currencyLabel` in the UI.
  static String money(num value) => _money.format(value);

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
