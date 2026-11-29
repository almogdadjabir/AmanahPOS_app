import 'dart:convert';

import 'package:amana_pos/common/services/local/local_storage.dart';
import 'package:amana_pos/features/settings/data/language_option.dart';

/// Language picker source: the server list, limited to languages the app
/// actually has strings for. Never empty (cache, then built-ins).
class LanguagesRepository {
  LanguagesRepository({
    required this.fetchRaw,
    required this.cache,
    required this.appLanguageCodes,
  });

  /// Returns the decoded JSON body of `GET api-public/v1/languages/`, or
  /// throws / returns null when it cannot be had.
  final Future<dynamic> Function() fetchRaw;
  final CacheStorage cache;

  /// Language codes with ARB strings (from `AppLocalizations`).
  final Set<String> appLanguageCodes;

  static const cacheKey = 'languages_v1';

  static const builtIn = <LanguageOption>[
    LanguageOption(
      code: 'en',
      name: 'English',
      englishName: 'English',
      rtl: false,
    ),
    LanguageOption(
      code: 'ar',
      name: 'العربية',
      englishName: 'Arabic',
      rtl: true,
    ),
  ];

  Future<List<LanguageOption>> load() async {
    try {
      final raw = await fetchRaw();
      final list = _parse(raw);
      if (list.isNotEmpty) {
        await _saveCache(raw);
        return list;
      }
    } catch (_) {}
    try {
      final cached = await cache.getValue(cacheKey);
      if (cached != null && cached.isNotEmpty) {
        final list = _parse(jsonDecode(cached));
        if (list.isNotEmpty) return list;
      }
    } catch (_) {}
    return builtIn.where((l) => appLanguageCodes.contains(l.code)).toList();
  }

  List<LanguageOption> _parse(dynamic raw) {
    final body = raw is Map && raw['data'] is Map ? raw['data'] : raw;
    final langs = body is Map ? body['languages'] : null;
    if (langs is! List) return const [];
    final seen = <String>{};
    return [
      for (final j in langs)
        if (LanguageOption.tryParse(j) case final o?)
          if (appLanguageCodes.contains(o.code) && seen.add(o.code)) o,
    ];
  }

  Future<void> _saveCache(dynamic raw) async {
    try {
      await cache.save(cacheKey, jsonEncode(raw));
    } catch (_) {}
  }
}
