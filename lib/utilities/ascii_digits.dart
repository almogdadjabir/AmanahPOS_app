/// [raw] with Arabic-Indic (٠-٩) and Persian (۰-۹) digits written as ASCII.
/// Nothing else changes: names are never rewritten.
String asciiDigits(String raw) {
  const arabicIndic = '٠١٢٣٤٥٦٧٨٩';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  final b = StringBuffer();
  for (final r in raw.runes) {
    final c = String.fromCharCode(r);
    final a = arabicIndic.indexOf(c);
    final p = persian.indexOf(c);
    b.write(a >= 0 ? a : (p >= 0 ? p : c));
  }
  return b.toString();
}
