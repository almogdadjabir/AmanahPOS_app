import 'package:amana_pos/common/services/local/local_storage.dart';
import 'package:amana_pos/features/settings/data/language_sync_service.dart';
import 'package:amana_pos/config/constants.dart';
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

void main() {
  late _Cache cache;
  late bool signedIn;
  late bool ok;
  late List<(String, String?)> calls;

  LanguageSyncService build() => LanguageSyncService(
    patch: (l, t) async {
      calls.add((l, t));
      if (!ok) throw StateError('offline');
      return true;
    },
    hasSession: () async => signedIn,
    fcmToken: () async => 'tok',
    cache: cache,
  );

  setUp(() {
    cache = _Cache();
    signedIn = true;
    ok = true;
    calls = [];
  });

  test('picks send language + this device token', () async {
    await build().push('ar');
    expect(calls, [('ar', 'tok')]);
    expect(cache.m[LanguageSyncService.pendingKey], isNull);
  });

  test('signed out: nothing sent, nothing pending', () async {
    signedIn = false;
    await build().push('ar');
    expect(calls, isEmpty);
    expect(cache.m[LanguageSyncService.pendingKey], isNull);
  });

  test('failure leaves a pending flag that flushPending retries', () async {
    ok = false;
    final s = build();
    await s.push('ar');
    expect(cache.m[LanguageSyncService.pendingKey], 'ar');
    ok = true;
    await s.flushPending();
    expect(calls.last, ('ar', 'tok'));
    expect(cache.m[LanguageSyncService.pendingKey], isNull);
  });

  test('flush replays the CURRENT locale, not a stale pending pick', () async {
    ok = false;
    final s = build();
    await s.push('ar'); // fails -> pending 'ar'
    cache.m[Constants.appLocale] = 'en'; // user later chose en
    ok = true;
    await s.flushPending();
    expect(calls.last, ('en', 'tok'));
    expect(cache.m[LanguageSyncService.pendingKey], isNull);
  });
}
