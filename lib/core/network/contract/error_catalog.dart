import 'dart:convert';

import 'package:dio/dio.dart';

class CatalogEntry {
  const CatalogEntry({
    required this.code,
    required this.retryClass,
    required this.messages,
    this.type,
    this.action,
    this.defaultRetryAfter,
  });

  final String code;
  final String retryClass;
  final String? type;
  final String? action;
  final int? defaultRetryAfter;
  final Map<String, String> messages;

  factory CatalogEntry.fromJson(Map<String, dynamic> j) => CatalogEntry(
    code: j['code'] as String,
    type: j['type'] as String?,
    retryClass: (j['retry_class'] as String?) ?? 'never',
    action: j['action'] as String?,
    defaultRetryAfter: (j['default_retry_after'] as num?)?.toInt(),
    messages: {
      for (final e in ((j['messages'] as Map?) ?? const {}).entries)
        e.key.toString(): e.value.toString(),
    },
  );
}

/// Offline message catalog (doc section 5). Used ONLY when there is no server
/// response; online, `error.message` is authoritative.
class ErrorCatalog {
  ErrorCatalog({
    required Future<String?> Function() read,
    required Future<void> Function(String value) write,
    required Dio dio,
    this.refetchEvery = const Duration(hours: 1),
    DateTime Function()? now,
  }) : _read = read,
       _write = write,
       _dio = dio,
       _now = now ?? DateTime.now;

  static const path = 'api-public/v1/errors/catalog/';
  static const fallbackAr = 'حدث خطأ ما. حاول مرة أخرى.';
  static const fallbackEn = 'Something went wrong. Please try again.';

  final Future<String?> Function() _read;
  final Future<void> Function(String) _write;
  final Dio _dio;
  final Duration refetchEvery;
  final DateTime Function() _now;

  int? version;
  String? etag;
  String defaultLanguage = 'ar';
  Map<String, CatalogEntry> _codes = {};
  DateTime? _lastFetch;
  bool _fetching = false;

  bool get isLoaded => _codes.isNotEmpty;

  /// Loads the last good copy from the device. Never throws.
  Future<void> load() async {
    try {
      final raw = await _read();
      if (raw == null) return;
      _apply(jsonDecode(raw) as Map<String, dynamic>, null);
    } catch (_) {}
  }

  /// Fetches the catalog (start, resume, or a newer version seen). A 304
  /// keeps the cached copy; any failure keeps the cached copy. Throttled to
  /// [refetchEvery] unless [force]. Never throws.
  Future<void> refresh({bool force = false}) async {
    if (_fetching) return; // the catalog's own response carries the header
    final last = _lastFetch;
    if (!force && last != null && _now().difference(last) < refetchEvery) {
      return;
    }
    _fetching = true;
    try {
      final v = version;
      final res = await _dio.get<dynamic>(
        path,
        queryParameters: {if (v != null) 'since': v},
        options: Options(
          headers: {if (etag != null) 'If-None-Match': etag},
          validateStatus: (s) =>
              s != null && (s == 304 || (s >= 200 && s < 300)),
        ),
      );
      _lastFetch = _now();
      if (res.statusCode == 304) return;
      final body = res.data is String
          ? jsonDecode(res.data as String)
          : res.data;
      final data = (body as Map)['data'] as Map<String, dynamic>;
      final tag = res.headers.value('etag');
      _apply(data, tag);
      await _write(jsonEncode({...data, '_etag': tag}));
    } catch (_) {
      // Offline or bad reply: keep using the last good copy.
    } finally {
      _fetching = false;
    }
  }

  void _apply(Map<String, dynamic> data, String? tag) {
    version = (data['version'] as num?)?.toInt();
    etag =
        tag ??
        data['_etag'] as String? ??
        (version != null ? '"v$version"' : null);
    defaultLanguage = (data['default_language'] as String?) ?? 'ar';
    _codes = {
      for (final c in (data['codes'] as List? ?? const []))
        if (c is Map)
          (c['code'] as String): CatalogEntry.fromJson(
            Map<String, dynamic>.from(c),
          ),
    };
  }

  /// `X-Error-Catalog-Version` seen on a response: refetch (full replace)
  /// when it is newer than the cached version. Never throws.
  Future<void> noteServerVersion(String? header) async {
    final v = int.tryParse(header ?? '');
    if (v == null) return;
    final mine = version;
    if (mine == null || v > mine) await refresh(force: true);
  }

  CatalogEntry? entry(String code) => _codes[code];

  /// Rendered offline message, or null when the code (or its text) is not in
  /// the cache.
  String? render(String code, String lang, [Map<String, dynamic>? params]) {
    final m = _codes[code]?.messages;
    if (m == null) return null;
    final tpl = m[lang] ?? m[defaultLanguage];
    if (tpl == null) return null;
    return renderTemplate(tpl, lang, params ?? const {});
  }

  /// Like [render] but never null: a generic localised fallback.
  String messageFor(String code, String lang, [Map<String, dynamic>? params]) =>
      render(code, lang, params) ?? (lang == 'ar' ? fallbackAr : fallbackEn);

  // ---- template rendering (doc section 5) --------------------------------

  static String renderTemplate(
    String tpl,
    String lang,
    Map<String, dynamic> params,
  ) {
    final out = StringBuffer();
    var i = 0;
    while (i < tpl.length) {
      final ch = tpl[i];
      if (ch != '{') {
        out.write(ch);
        i++;
        continue;
      }
      final end = _matchBrace(tpl, i);
      if (end < 0) {
        out.write(ch);
        i++;
        continue;
      }
      out.write(_renderGroup(tpl.substring(i + 1, end), lang, params));
      i = end + 1;
    }
    return out.toString();
  }

  static int _matchBrace(String s, int open) {
    var depth = 0;
    for (var i = open; i < s.length; i++) {
      if (s[i] == '{') depth++;
      if (s[i] == '}' && --depth == 0) return i;
    }
    return -1;
  }

  static String _renderGroup(
    String body,
    String lang,
    Map<String, dynamic> params,
  ) {
    final comma = body.indexOf(',');
    if (comma < 0) {
      final key = body.trim();
      // A missing param leaves the literal {name}, exactly as the server.
      return params.containsKey(key) ? '${params[key]}' : '{$key}';
    }
    final name = body.substring(0, comma).trim();
    var rest = body.substring(comma + 1).trimLeft();
    if (!rest.startsWith('plural')) return '{$body}';
    final branches = <String, String>{};
    // rest looks like: plural zero{..} one{..} other{{count} items}
    while (true) {
      final open = rest.indexOf('{');
      if (open < 0) break;
      final cat = rest.substring(0, open).trim().split(RegExp(r'\s+')).last;
      final end = _matchBrace(rest, open);
      if (end < 0) break;
      branches[cat] = rest.substring(open + 1, end);
      rest = rest.substring(end + 1);
    }
    final value = num.tryParse('${params[name] ?? ''}');
    final cat = value == null ? 'other' : _category(lang, value.toInt());
    final chosen = branches[cat] ?? branches['other'] ?? '';
    return renderTemplate(chosen, lang, params);
  }

  static String _category(String lang, int n) {
    if (lang == 'ar') {
      if (n == 0) return 'zero';
      if (n == 1) return 'one';
      if (n == 2) return 'two';
      final m = n % 100;
      if (m >= 3 && m <= 10) return 'few';
      if (m >= 11 && m <= 99) return 'many';
      return 'other';
    }
    return n == 1 ? 'one' : 'other';
  }
}
