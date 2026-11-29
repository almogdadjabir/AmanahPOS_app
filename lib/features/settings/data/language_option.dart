/// One entry of `GET /api-public/v1/languages/`.
class LanguageOption {
  const LanguageOption({
    required this.code,
    required this.name,
    required this.englishName,
    required this.rtl,
  });

  final String code;

  /// Native name ("العربية"), shown in the picker.
  final String name;
  final String englishName;
  final bool rtl;

  static LanguageOption? tryParse(dynamic j) {
    if (j is! Map) return null;
    final code = j['code']?.toString().trim().toLowerCase() ?? '';
    if (code.isEmpty) return null;
    final name = j['name']?.toString().trim() ?? '';
    final english = j['english_name']?.toString().trim() ?? '';
    return LanguageOption(
      code: code,
      name: name.isNotEmpty ? name : (english.isNotEmpty ? english : code),
      englishName: english.isNotEmpty ? english : code,
      rtl: j['rtl'] == true,
    );
  }
}
