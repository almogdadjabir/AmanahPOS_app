import 'package:amana_pos/features/customers/data/models/responses/customer_response_dto.dart';
import 'package:amana_pos/utilities/ascii_digits.dart';

final RegExp _arabic = RegExp(r'[؀-ۿ]');
final RegExp _latin = RegExp(r'[A-Za-z]');

bool _isArabic(String s) => s.isNotEmpty && _arabic.hasMatch(s[0]);

/// First character, upper-cased for Latin and with hamza forms of alef folded
/// to a plain alef for Arabic. Digits and symbols fall under "#".
String customerHeaderLetter(CustomerData c) {
  final name = (c.name ?? '').trim();
  if (name.isEmpty) return '#';
  final first = String.fromCharCode(name.runes.first);
  if (_arabic.hasMatch(first)) {
    return const {'إ': 'أ', 'آ': 'أ', 'ٱ': 'أ'}[first] ?? first;
  }
  if (_latin.hasMatch(first)) return first.toUpperCase();
  return '#';
}

/// Arabic: first letter. Latin: first letters of up to two words.
String customerInitials(CustomerData c) {
  final name = (c.name ?? '').trim();
  if (name.isEmpty) return '#';
  if (_isArabic(name)) return String.fromCharCode(name.runes.first);
  final words = name.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  return words
      .take(2)
      .map((w) => String.fromCharCode(w.runes.first).toUpperCase())
      .join();
}

/// "0912 345 678" for a local 10-digit number; anything else as typed.
String groupPhone(String phone) {
  final p = phone.trim();
  return RegExp(r'^0\d{9}$').hasMatch(p)
      ? '${p.substring(0, 4)} ${p.substring(4, 7)} ${p.substring(7)}'
      : p;
}

/// Keeps a phone number left-to-right inside right-to-left text.
String ltrIsolate(String s) => '\u2066$s\u2069';

/// The number as wa.me wants it: digits with the country code. Local numbers
/// are Sudan (0…, or 9 digits) or UAE (05…). Also how two numbers compare.
String whatsappNumber(String phone) {
  var d = asciiDigits(phone).replaceAll(RegExp(r'[^0-9]'), '');
  if (d.isEmpty) return '';
  if (phone.trim().startsWith('+')) return d;
  if (d.startsWith('00')) return d.substring(2);
  if (d.startsWith('05') && d.length == 10) return '971${d.substring(1)}';
  if (d.startsWith('0') && d.length == 10) return '249${d.substring(1)}';
  if (d.length == 9 && (d.startsWith('9') || d.startsWith('1'))) {
    return '249$d';
  }
  return d;
}

/// Groups consecutive customers that share a header letter.
List<MapEntry<String, List<CustomerData>>> groupCustomers(
  List<CustomerData> customers,
) {
  final groups = <MapEntry<String, List<CustomerData>>>[];
  for (final c in customers) {
    final letter = customerHeaderLetter(c);
    if (groups.isNotEmpty && groups.last.key == letter) {
      groups.last.value.add(c);
    } else {
      groups.add(MapEntry(letter, [c]));
    }
  }
  return groups;
}

/// A number without its zero prefix or country code (Sudan 249, UAE 971), so
/// 0912776979, 912776979 and +249912776979 compare equal and a partial number
/// still matches inside it.
String _significantDigits(String phone) {
  var d = asciiDigits(phone).replaceAll(RegExp(r'[^0-9]'), '');
  if (d.startsWith('00')) d = d.substring(2);
  d = d.replaceFirst(RegExp(r'^0+'), '');
  final cc = RegExp(r'^(249|971)(\d{9})$').firstMatch(d);
  return cc == null ? d : cc.group(2)!;
}

/// Whether a customer answers a search. Names and email match as typed (with
/// Arabic-Indic digits read as ASCII); a number-looking query also matches the
/// phone in any local or international format. Nothing is rewritten.
bool customerMatches(
  String query, {
  String name = '',
  String phone = '',
  String email = '',
}) {
  final q = asciiDigits(query).trim().toLowerCase();
  if (q.isEmpty) return true;
  if (asciiDigits(name).toLowerCase().contains(q) ||
      email.toLowerCase().contains(q)) {
    return true;
  }
  if (!RegExp(r'^[\d\s+()\-]+$').hasMatch(q)) return false;
  final wanted = _significantDigits(q);
  return wanted.isNotEmpty && _significantDigits(phone).contains(wanted);
}
