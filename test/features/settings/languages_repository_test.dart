import 'package:amana_pos/common/services/local/local_storage.dart';
import 'package:amana_pos/core/network/contract/api_headers_interceptor.dart';
import 'package:amana_pos/features/settings/data/languages_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class _Cache implements CacheStorage {
  final m = <String, String?>{};
  @override
  Future<String?> getValue(String key) async => m[key];
  @override
  Future<bool> save(String key, String? value) async {
    m[key] = value;
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

const _body = {
  'success': true,
  'data': {
    'default': 'ar',
    'languages': [
      {'code': 'ar', 'name': 'العربية', 'english_name': 'Arabic', 'rtl': true},
      {
        'code': 'en',
        'name': 'English',
        'english_name': 'English',
        'rtl': false,
      },
      {'code': 'uz', 'name': 'Oʻzbek', 'english_name': 'Uzbek', 'rtl': false},
    ],
  },
};

void main() {
  late _Cache cache;
  setUp(() => cache = _Cache());

  LanguagesRepository repo(Future<dynamic> Function() f) => LanguagesRepository(
    fetchRaw: f,
    cache: cache,
    appLanguageCodes: {'ar', 'en'},
  );

  test('server list limited to languages the app has strings for', () async {
    final l = await repo(() async => _body).load();
    expect(l.map((e) => e.code), ['ar', 'en']);
    expect(l.first.name, 'العربية');
    expect(l.first.rtl, isTrue);
  });

  test('fetch fails: cached list is used', () async {
    await repo(() async => _body).load();
    final l = await repo(() async => throw Exception('offline')).load();
    expect(l.map((e) => e.code), ['ar', 'en']);
  });

  test('fetch fails and no cache: built-ins, never empty', () async {
    final l = await repo(() async => throw Exception('offline')).load();
    expect(l.map((e) => e.code), ['en', 'ar']);
  });

  test('malformed body falls back to built-ins', () async {
    final l = await repo(() async => {'data': 'nope'}).load();
    expect(l.map((e) => e.code), ['en', 'ar']);
  });

  test('interceptor only sends codes the app can render', () {
    expect(ApiHeadersInterceptor.normalizeLanguage('ar-SA'), 'ar');
    expect(ApiHeadersInterceptor.normalizeLanguage('uz'), 'en');
    expect(ApiHeadersInterceptor.normalizeLanguage(null), 'en');
  });
}
