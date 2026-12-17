import 'package:amana_pos/utilities/format.dart';
import 'package:intl/intl.dart';

/// Home amounts follow the shared money policy (cents kept when present) so
/// they agree with Reports, Sales history and the receipt.
String homeMoney(double value) => AppFormat.money(value);

/// Quantity without a trailing ".0".
String homeQty(double value) {
  if (value == value.roundToDouble()) return value.round().toString();
  // Loose sales are fractional (0.25 kg): up to 3 places, trailing zeros cut.
  final text = value.toStringAsFixed(3);
  return text.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}

String _latin(String s) {
  const arabicIndic = '٠١٢٣٤٥٦٧٨٩';
  final b = StringBuffer();
  for (final r in s.runes) {
    final c = String.fromCharCode(r);
    final i = arabicIndic.indexOf(c);
    b.write(i >= 0 ? '$i' : c);
  }
  return b.toString();
}

/// "Sun 15 Nov 2026" in the app language, Latin digits.
String homeDate(String isoDate, String locale) {
  final parsed = DateTime.tryParse(isoDate) ?? DateTime.now();
  return _latin(DateFormat('EEE d MMM yyyy', locale).format(parsed));
}
