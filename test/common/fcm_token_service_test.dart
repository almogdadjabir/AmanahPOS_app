import 'package:amana_pos/common/services/local/local_storage.dart';
import 'package:amana_pos/common/services/notifications/fcm_token_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockCache extends Mock implements CacheStorage {}

const _token = 'a-push-token-long-enough-to-keep';

void main() {
  late _MockCache cache;
  var calls = 0;

  setUp(() {
    calls = 0;
    cache = _MockCache();
    when(() => cache.getValue(any())).thenAnswer((_) async => null);
    when(() => cache.save(any(), any())).thenAnswer((_) async => true);
    when(() => cache.setBool(any(), any())).thenAnswer((_) async => true);
  });

  /// Google has no token for the first [failures] asks.
  FcmTokenService service(int failures) => FcmTokenService(
    cacheStorage: cache,
    retryDelay: Duration.zero,
    fetchToken: () async => ++calls <= failures ? null : _token,
    tokenRefreshes: () => const Stream<String>.empty(),
  );

  test('startup asks three times before giving up', () async {
    await service(2).initialize();
    expect(calls, 3);
    verify(() => cache.save('fcm_token', _token)).called(1);
  });

  test('startup stops asking after the third failure', () async {
    await service(9).initialize();
    expect(calls, 3);
    verifyNever(() => cache.save('fcm_token', any()));
  });

  test('a caller that is waiting (sign in) gets one try only', () async {
    expect(await service(9).getToken(), isNull);
    expect(calls, 1);
  });

  group('deleteToken (logout)', () {
    test(
      'clears the cache, deletes the Firebase token, fetches a new one',
      () async {
        var deleted = 0;
        final svc = FcmTokenService(
          cacheStorage: cache,
          retryDelay: Duration.zero,
          fetchToken: () async => ++calls == 1 ? _token : '$_token-new',
          tokenRefreshes: () => const Stream<String>.empty(),
          deleteFirebaseToken: () async => deleted++,
        );
        await svc.initialize();
        expect(await svc.getToken(), _token);

        await svc.deleteToken();

        expect(deleted, 1);
        verify(() => cache.save('fcm_token', null)).called(1);
        // The old token is never handed back: Firebase issues a new one.
        expect(await svc.getToken(), '$_token-new');
      },
    );

    test('a Firebase failure is swallowed', () async {
      final svc = FcmTokenService(
        cacheStorage: cache,
        retryDelay: Duration.zero,
        fetchToken: () async => _token,
        tokenRefreshes: () => const Stream<String>.empty(),
        deleteFirebaseToken: () async => throw StateError('no play services'),
      );
      await svc.deleteToken(); // must not throw
    });
  });
}
