import 'dart:convert';
import 'dart:typed_data';

import 'package:amana_pos/core/network/contract/api_error.dart';
import 'package:amana_pos/core/network/contract/api_headers_interceptor.dart';
import 'package:amana_pos/core/network/contract/catalog_version_interceptor.dart';
import 'package:amana_pos/core/network/contract/error_catalog.dart';
import 'package:amana_pos/core/network/contract/idempotency.dart';
import 'package:amana_pos/core/network/contract/retry_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

typedef Reply = ({int status, Object? body, Map<String, String> headers});

class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.replies);
  final List<Object> replies; // Reply or DioException
  final seen = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    seen.add(options);
    final r = replies[(seen.length - 1).clamp(0, replies.length - 1)];
    if (r is DioException) {
      throw DioException(requestOptions: options, type: r.type);
    }
    final reply = r as Reply;
    return ResponseBody.fromString(
      reply.body is String ? reply.body as String : jsonEncode(reply.body),
      reply.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        for (final e in reply.headers.entries) e.key: [e.value],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Reply reply(int status, Object? body, [Map<String, String> h = const {}]) =>
    (status: status, body: body, headers: h);

Map<String, dynamic> env(Map<String, dynamic> e) => {
  'success': false,
  'error': e,
};

final netErr = DioException(
  requestOptions: RequestOptions(),
  type: DioExceptionType.connectionError,
);

Dio dioWith(FakeAdapter a, {List<Interceptor> extra = const []}) {
  final d = Dio(BaseOptions(baseUrl: 'http://x/'));
  d.httpClientAdapter = a;
  d.interceptors.addAll(extra);
  return d;
}

Response resp(int status, Object? data, [Map<String, String> h = const {}]) =>
    Response(
      requestOptions: RequestOptions(),
      statusCode: status,
      data: data,
      headers: Headers.fromMap({
        for (final e in h.entries) e.key: [e.value],
      }),
    );

void main() {
  tearDown(() => ApiError.catalogEntry = null);

  group('ApiError parser', () {
    test('full envelope with fields', () {
      final e = ApiError.fromResponse(
        resp(
          400,
          env({
            'code': 'VALIDATION_ERROR',
            'type': 'validation',
            'message': 'Bad',
            'params': {'a': 1},
            'retryable': false,
            'retry_after': null,
            'action': 'fix_input',
            'details': {
              'quantity': ['legacy text'],
            },
            'fields': [
              {
                'field': 'quantity',
                'code': 'FIELD_TOO_SMALL',
                'message': 'min 1',
              },
            ],
            'request_id': 'req_1',
          }),
        ),
      );
      expect(e.canonicalCode, 'VALIDATION_ERROR');
      expect(e.retryClass, RetryClass.never);
      expect(e.fieldErrors.single.code, 'FIELD_TOO_SMALL');
      expect(e.displayMessage, 'min 1'); // fields preferred over details
      expect(e.requestId, 'req_1');
    });

    test('legacy details only', () {
      final e = ApiError.fromResponse(
        resp(
          400,
          env({
            'code': 'VALIDATION_ERROR',
            'message': 'Bad',
            'details': {
              'phone': ['too short', 'x'],
            },
            'fields': null,
          }),
        ),
      );
      expect(e.fieldErrors.map((f) => f.message), ['too short', 'x']);
      expect(e.displayMessage, 'too short\nx');
    });

    test('3-key sync legacy envelope maps lowercase codes', () {
      for (final c in {
        'token_expired': 'TOKEN_EXPIRED',
        'token_invalid': 'TOKEN_INVALID',
        'account_disabled': 'ACCOUNT_INACTIVE',
        'device_revoked': 'DEVICE_REVOKED',
      }.entries) {
        final e = ApiError.fromResponse(
          resp(401, env({'code': c.key, 'message': 'm', 'details': null}), {
            'x-request-id': 'hdr_1',
          }),
        );
        expect(e.canonicalCode, c.value);
        expect(e.requestId, 'hdr_1'); // falls back to header
      }
      expect(
        ApiError.fromResponse(
          resp(401, env({'code': 'token_expired', 'message': 'm'})),
        ).retryClass,
        RetryClass.reauth,
      );
    });

    test('renamed codes and pairing error_code', () {
      expect(
        ApiError.fromResponse(
          resp(400, env({'code': 'PARSE_ERROR'})),
        ).canonicalCode,
        'MALFORMED_REQUEST',
      );
      expect(
        ApiError.fromResponse(
          resp(429, env({'code': 'THROTTLED'})),
        ).canonicalCode,
        'RATE_LIMITED',
      );
      final p = ApiError.fromResponse(
        resp(
          400,
          env({
            'code': 'pairing_code_expired',
            'error_code': 'PAIRING_CODE_EXPIRED',
            'message': 'm',
          }),
        ),
      );
      expect(p.canonicalCode, 'PAIRING_CODE_EXPIRED');
    });

    test('retry classes', () {
      ApiError r(
        int s,
        Map<String, dynamic> e, [
        Map<String, String> h = const {},
      ]) => ApiError.fromResponse(resp(s, env(e), h));
      expect(
        r(422, {'code': 'INSUFFICIENT_STOCK', 'retryable': false}).retryClass,
        RetryClass.never,
      );
      expect(
        r(429, {
          'code': 'RATE_LIMITED',
          'retryable': true,
          'retry_after': 7,
        }).retryClass,
        RetryClass.after,
      );
      expect(
        r(
          429,
          {'code': 'RATE_LIMITED', 'retryable': true},
          {'retry-after': '9'},
        ).retryAfter,
        9,
      );
      expect(
        r(503, {'code': 'SERVICE_UNAVAILABLE', 'retryable': true}).retryClass,
        RetryClass.backoff,
      );
      expect(
        r(401, {'code': 'TOKEN_EXPIRED', 'retryable': false}).retryClass,
        RetryClass.reauth,
      );
      expect(ApiError.fromDioException(netErr).retryClass, RetryClass.backoff);
      // Unknown code: use message + retryable only.
      expect(
        r(422, {'code': 'BRAND_NEW', 'retryable': false}).retryClass,
        RetryClass.never,
      );
    });

    test('non-envelope body falls back to status hint; replay header', () {
      expect(
        ApiError.fromResponse(resp(502, '<html>')).retryClass,
        RetryClass.backoff,
      );
      expect(
        ApiError.fromResponse(resp(404, '<html>')).retryClass,
        RetryClass.never,
      );
      expect(
        ApiError.fromResponse(
          resp(200, {}, {'idempotent-replayed': 'true'}),
        ).isReplayed,
        isTrue,
      );
    });

    test('non-transient transport errors are not network/backoff', () {
      final e = ApiError.fromDioException(
        DioException(
          requestOptions: RequestOptions(),
          type: DioExceptionType.badCertificate,
        ),
      );
      expect(e.isNetwork, isFalse);
      expect(e.retryClass, RetryClass.never);
    });

    test('trace holds only code and request id', () {
      ApiErrorTrace.record(const ApiError(code: 'X', requestId: 'req_9'));
      expect(ApiErrorTrace.detailsLine, 'X · req_9');
      ApiErrorTrace.record(ApiError.fromDioException(netErr));
      expect(ApiErrorTrace.detailsLine, 'X · req_9'); // not erased by a timeout
    });
  });

  group('headers', () {
    test('sent on every request, language normalised, never throws', () async {
      final a = FakeAdapter([reply(200, {})]);
      final d = dioWith(
        a,
        extra: [
          ApiHeadersInterceptor(
            readLanguage: () async => 'ar-SD',
            readDeviceId: () async => 'dev-1',
            readAppVersion: () async => '1.4.2',
            platform: 'android',
          ),
        ],
      );
      await d.get('api-public/v1/x/');
      final h = a.seen.single.headers;
      expect(h['Accept-Language'], 'ar');
      expect(h['X-Device-ID'], 'dev-1');
      expect(h['X-App-Version'], '1.4.2');
      expect(h['X-Platform'], 'android');
    });

    test('unknown language sends en; failing reader omits header', () async {
      final a = FakeAdapter([reply(200, {})]);
      final d = dioWith(
        a,
        extra: [
          ApiHeadersInterceptor(
            readLanguage: () async => null,
            readDeviceId: () async => throw StateError('x'),
            readAppVersion: () async => '',
            platform: 'ios',
          ),
        ],
      );
      await d.get('x');
      final h = a.seen.single.headers;
      expect(h['Accept-Language'], 'en');
      expect(h.containsKey('X-Device-ID'), isFalse);
      expect(h.containsKey('X-App-Version'), isFalse);
      expect(h['X-Platform'], 'ios');
    });
  });

  group('retry policy', () {
    final waits = <Duration>[];
    Dio build(FakeAdapter a) {
      waits.clear();
      final d = dioWith(a);
      d.interceptors.add(
        ApiRetryInterceptor(d, sleep: (w) async => waits.add(w)),
      );
      return d;
    }

    test(
      'total auto-wait is one budget, and a cancelled request stops',
      () async {
        final a = FakeAdapter([
          reply(
            429,
            env({'code': 'RATE_LIMITED', 'retryable': true, 'retry_after': 40}),
          ),
        ]);
        final d = dioWith(a);
        d.interceptors.add(
          ApiRetryInterceptor(d, sleep: (w) async => waits.add(w)),
        );
        waits.clear();
        // 40s fits the 60s budget once; the second 40s does not.
        await expectLater(d.get('x'), throwsA(isA<DioException>()));
        expect(waits, [const Duration(seconds: 40)]);
        expect(a.seen.length, 2);

        final b = FakeAdapter([
          reply(
            429,
            env({'code': 'RATE_LIMITED', 'retryable': true, 'retry_after': 1}),
          ),
          reply(200, {'ok': true}),
        ]);
        final token = CancelToken();
        final d2 = dioWith(b);
        d2.interceptors.add(
          ApiRetryInterceptor(d2, sleep: (w) async => token.cancel()),
        );
        await expectLater(
          d2.get('x', cancelToken: token),
          throwsA(isA<DioException>()),
        );
        expect(b.seen.length, 1); // never replayed after the cancel
      },
    );

    test('never: no retry', () async {
      final a = FakeAdapter([
        reply(422, env({'code': 'INSUFFICIENT_STOCK', 'retryable': false})),
      ]);
      await expectLater(build(a).get('x'), throwsA(isA<DioException>()));
      expect(a.seen.length, 1);
      expect(waits, isEmpty);
    });

    test('after: waits retry_after then retries', () async {
      final a = FakeAdapter([
        reply(
          429,
          env({'code': 'RATE_LIMITED', 'retryable': true, 'retry_after': 3}),
        ),
        reply(200, {'ok': true}),
      ]);
      final r = await build(a).post('x', data: {'a': 1});
      expect(r.statusCode, 200);
      expect(waits, [
        const Duration(seconds: 3),
      ]); // refusal => safe even w/o key
    });

    test('after longer than cap is left to the UI countdown', () async {
      final a = FakeAdapter([
        reply(
          429,
          env({'code': 'OTP_COOLDOWN', 'retryable': true, 'retry_after': 300}),
        ),
      ]);
      await expectLater(build(a).get('x'), throwsA(isA<DioException>()));
      expect(a.seen.length, 1);
    });

    test('backoff: exponential, jittered, capped tries, GET', () async {
      final a = FakeAdapter([
        reply(503, env({'code': 'SERVICE_UNAVAILABLE', 'retryable': true})),
      ]);
      await expectLater(build(a).get('x'), throwsA(isA<DioException>()));
      expect(a.seen.length, 5); // gives up after 5 tries
      expect(waits.length, 4);
      final bases = [1, 2, 4, 8];
      for (var i = 0; i < 4; i++) {
        expect(
          waits[i].inMilliseconds,
          inInclusiveRange(bases[i] * 500, bases[i] * 1000),
        );
      }
    });

    test('backoff succeeds after transient failures', () async {
      final a = FakeAdapter([
        reply(500, env({'code': 'INTERNAL_SERVER_ERROR', 'retryable': true})),
        reply(200, {'ok': 1}),
      ]);
      expect((await build(a).get('x')).statusCode, 200);
      expect(a.seen.length, 2);
    });

    test('network failure behaves like backoff (GET)', () async {
      final a = FakeAdapter([netErr, reply(200, {})]);
      expect((await build(a).get('x')).statusCode, 200);
      expect(a.seen.length, 2);
    });

    test(
      'POST without key is NOT replayed on 5xx/network; with key it is',
      () async {
        var a = FakeAdapter([netErr, reply(200, {})]);
        await expectLater(
          build(a).post('x', data: {}),
          throwsA(isA<DioException>()),
        );
        expect(a.seen.length, 1);

        a = FakeAdapter([netErr, reply(200, {})]);
        final r = await build(a).post(
          'x',
          data: {},
          options: Options(headers: {'Idempotency-Key': 'k'}),
        );
        expect(r.statusCode, 200);
        expect(a.seen.map((o) => o.headers['Idempotency-Key']), ['k', 'k']);
      },
    );

    test('known offline: no automatic network retry', () async {
      final a = FakeAdapter([netErr, reply(200, {})]);
      final d = dioWith(a);
      d.interceptors.add(
        ApiRetryInterceptor(
          d,
          sleep: (w) async => waits.add(w),
          isOnline: () async => false,
        ),
      );
      await expectLater(d.get('x'), throwsA(isA<DioException>()));
      expect(a.seen.length, 1);
    });

    test('reauth passes through (owned by AppInterceptors)', () async {
      final a = FakeAdapter([
        reply(401, env({'code': 'TOKEN_EXPIRED', 'retryable': false})),
      ]);
      await expectLater(build(a).get('x'), throwsA(isA<DioException>()));
      expect(a.seen.length, 1);
    });
  });

  group('idempotency key lifecycle', () {
    late Map<String, String> disk;
    late List<String> events;
    IdempotencyKeyStore store() => IdempotencyKeyStore(
      read: (k) async => disk[k],
      write: (k, v) async {
        events.add(v == null ? 'del' : 'put');
        v == null ? disk.remove(k) : disk[k] = v;
      },
    );
    setUp(() {
      disk = {};
      events = [];
    });

    test(
      'created once, persisted, reused on retry, survives restart',
      () async {
        final intent = IdempotencyKeyStore.intentFor('p', {'q': 1, 'a': 2});
        final k1 = await store().keyFor(intent);
        expect(events, ['put']); // written before it was returned
        expect(await store().keyFor(intent), k1); // new instance == restart
        expect(events, ['put']);
      },
    );

    test('canonical body: key order does not matter, content does', () {
      expect(
        IdempotencyKeyStore.intentFor('p', {'a': 1, 'b': 2}),
        IdempotencyKeyStore.intentFor('p', {'b': 2, 'a': 1}),
      );
      expect(
        IdempotencyKeyStore.intentFor('p', {'a': 1}),
        isNot(IdempotencyKeyStore.intentFor('p', {'a': 2})),
      );
      expect(
        IdempotencyKeyStore.intentFor('p', {}),
        isNot(IdempotencyKeyStore.intentFor('q', {})),
      );
    });

    test('stale key expires: same payload later is a new intent', () async {
      var t = DateTime(2030);
      final s = IdempotencyKeyStore(
        read: (k) async => disk[k],
        write: (k, v) async => v == null ? disk.remove(k) : disk[k] = v,
        now: () => t,
      );
      final i = IdempotencyKeyStore.intentFor('p', {});
      final k1 = await s.keyFor(i);
      t = t.add(const Duration(hours: 1));
      expect(await s.keyFor(i), k1);
      t = t.add(const Duration(hours: 7));
      expect(await s.keyFor(i), isNot(k1));
    });

    test('new intent after completion gets a new key', () async {
      final i = IdempotencyKeyStore.intentFor('p', {});
      final k1 = await store().keyFor(i);
      await store().complete(i);
      expect(await store().keyFor(i), isNot(k1));
    });

    test(
      'outcome rules: stored outcomes end the intent, transient keep it',
      () {
        bool ends(int? s) => IdempotencyKeyStore.endsIntent(
          response: s == null ? null : resp(s, {}),
        );
        expect(ends(200), isTrue);
        expect(ends(400), isTrue); // stored VALIDATION_ERROR => new key next
        expect(ends(422), isFalse); // not stored: same key may still succeed
        expect(ends(409), isFalse);
        expect(ends(500), isFalse);
        expect(ends(503), isFalse);
        expect(ends(429), isFalse);
        expect(ends(null), isFalse); // network drop keeps the key
      },
    );

    test('replay detection', () {
      expect(
        IdempotencyKeyStore.isReplay(
          resp(200, {}, {'idempotent-replayed': 'true'}),
        ),
        isTrue,
      );
      expect(IdempotencyKeyStore.isReplay(resp(200, {})), isFalse);
    });

    test('IDEMPOTENCY_KEY_REUSED is parsed as a client bug', () {
      expect(
        ApiError.fromResponse(
          resp(422, env({'code': 'IDEMPOTENCY_KEY_REUSED'})),
        ).isKeyReused,
        isTrue,
      );
    });
  });

  group('server signals', () {
    test('catalog is the source of truth for retry class and delay', () {
      ApiError.catalogEntry = (c) => c == 'BRAND_NEW'
          ? const CatalogEntry(
              code: 'BRAND_NEW',
              retryClass: 'after',
              defaultRetryAfter: 11,
              messages: {},
            )
          : null;
      final e = ApiError.fromResponse(
        resp(429, env({'code': 'BRAND_NEW', 'retryable': true})),
      );
      expect(e.retryClass, RetryClass.after);
      expect(e.effectiveRetryAfter, 11);
      // reauth codes keep their hard rule over any catalog text
      expect(
        ApiError.fromResponse(
          resp(401, env({'code': 'TOKEN_EXPIRED'})),
        ).retryClass,
        RetryClass.reauth,
      );
    });

    test('network failure carries NETWORK_UNAVAILABLE', () {
      final e = ApiError.fromDioException(netErr);
      expect(e.canonicalCode, 'NETWORK_UNAVAILABLE');
      expect(e.retryClass, RetryClass.backoff);
    });

    test('X-Error-Catalog-Version newer => full refetch, no loop', () async {
      final body = {
        'success': true,
        'data': {
          'version': 5,
          'default_language': 'ar',
          'codes': [
            {
              'code': 'NETWORK_UNAVAILABLE',
              'retry_class': 'backoff',
              'messages': {'ar': 'لا يوجد اتصال', 'en': 'No connection'},
            },
          ],
        },
      };
      final a = FakeAdapter([
        reply(200, body, {'etag': '"v5"', 'x-error-catalog-version': '5'}),
      ]);
      late ErrorCatalog c;
      final d = dioWith(
        a,
        extra: [CatalogVersionInterceptor((v) => c.noteServerVersion(v))],
      );
      c = ErrorCatalog(read: () async => null, write: (_) async {}, dio: d);
      await c.noteServerVersion('5');
      expect(c.version, 5);
      expect(a.seen.length, 1); // the catalog's own header did not re-trigger
      await c.noteServerVersion('5'); // not newer: nothing
      await c.noteServerVersion('4');
      await c.noteServerVersion(null);
      expect(a.seen.length, 1);
      expect(c.render('NETWORK_UNAVAILABLE', 'en'), 'No connection');
    });
  });

  group('error catalog', () {
    final body = {
      'success': true,
      'data': {
        'version': 3,
        'default_language': 'ar',
        'codes': [
          {
            'code': 'INSUFFICIENT_STOCK',
            'type': 'business',
            'retry_class': 'never',
            'messages': {
              'ar': 'غير كافية {product}: {available}',
              'en': 'Not enough {product}. Available: {available}.',
            },
          },
          {
            'code': 'ITEMS',
            'retry_class': 'never',
            'messages': {
              'en': '{count, plural, one{one item} other{{count} items}}',
              'ar':
                  '{count, plural, zero{لا} one{واحد} two{اثنان} few{{count} قليل} many{{count} كثير} other{{count} آخر}}',
            },
          },
        ],
      },
    };

    test(
      'fetch, store, render offline; 304 keeps cache; since+etag sent',
      () async {
        String? disk;
        final a = FakeAdapter([
          reply(200, body, {'etag': '"v3"'}),
          reply(304, '', {'etag': '"v3"'}),
          netErr,
        ]);
        final c = ErrorCatalog(
          read: () async => disk,
          write: (v) async => disk = v,
          dio: dioWith(a),
          now: () => DateTime(2030),
        );
        await c.refresh(force: true);
        expect(c.version, 3);
        expect(disk, isNotNull);
        await c.refresh(force: true); // 304
        expect(a.seen[1].headers['If-None-Match'], '"v3"');
        expect(a.seen[1].queryParameters['since'], 3);
        expect(
          c.render('INSUFFICIENT_STOCK', 'en', {
            'product': 'Milk',
            'available': 3,
          }),
          'Not enough Milk. Available: 3.',
        );
        await c.refresh(force: true); // offline: cache kept
        expect(c.isLoaded, isTrue);

        // restart: loads from device
        final c2 = ErrorCatalog(
          read: () async => disk,
          write: (_) async {},
          dio: dioWith(FakeAdapter([netErr])),
        );
        await c2.load();
        expect(c2.version, 3);
        expect(c2.etag, '"v3"');
      },
    );

    test(
      'missing param keeps literal; missing code gives fallback, no crash',
      () async {
        final c = ErrorCatalog(
          read: () async => jsonEncode(body['data']),
          write: (_) async {},
          dio: dioWith(FakeAdapter([netErr])),
        );
        await c.load();
        expect(
          c.render('INSUFFICIENT_STOCK', 'en', {'product': 'Milk'}),
          'Not enough Milk. Available: {available}.',
        );
        expect(c.render('NOPE', 'en'), isNull);
        expect(c.messageFor('NOPE', 'en'), ErrorCatalog.fallbackEn);
        expect(c.messageFor('NOPE', 'ar'), ErrorCatalog.fallbackAr);
        // language fallback to default_language
        expect(
          c.render('INSUFFICIENT_STOCK', 'fr', {
            'product': 'x',
            'available': 1,
          }),
          contains('غير كافية'),
        );
      },
    );

    test('plural categories', () async {
      final c = ErrorCatalog(
        read: () async => jsonEncode(body['data']),
        write: (_) async {},
        dio: dioWith(FakeAdapter([netErr])),
      );
      await c.load();
      String en(Object n) => c.render('ITEMS', 'en', {'count': n})!;
      expect(en(1), 'one item');
      expect(en(5), '5 items');
      expect(en('x'), 'x items'); // non-numeric uses other
      String ar(int n) => c.render('ITEMS', 'ar', {'count': n})!;
      expect(ar(0), 'لا');
      expect(ar(1), 'واحد');
      expect(ar(2), 'اثنان');
      expect(ar(5), '5 قليل');
      expect(ar(12), '12 كثير');
      expect(ar(100), '100 آخر');
    });

    test('first-time offline with nothing cached does not crash', () async {
      final c = ErrorCatalog(
        read: () async => null,
        write: (_) async {},
        dio: dioWith(FakeAdapter([netErr])),
      );
      await c.load();
      await c.refresh();
      expect(c.isLoaded, isFalse);
      expect(c.messageFor('X', 'en'), ErrorCatalog.fallbackEn);
    });
  });
}
