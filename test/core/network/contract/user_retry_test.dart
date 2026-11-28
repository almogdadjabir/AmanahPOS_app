import 'dart:convert';
import 'dart:typed_data';

import 'package:amana_pos/core/api/request_handler.dart';
import 'package:amana_pos/core/network/contract/api_error.dart';
import 'package:amana_pos/core/network/contract/api_error_ui.dart';
import 'package:amana_pos/core/network/contract/api_retry_prompt.dart';
import 'package:amana_pos/core/network/contract/error_catalog.dart';
import 'package:amana_pos/core/network/dio_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _A implements HttpClientAdapter {
  _A(this.replies);
  final List<(int, Object)> replies;
  final seen = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? s,
    Future<void>? c,
  ) async {
    seen.add(o);
    final r = replies[(seen.length - 1).clamp(0, replies.length - 1)];
    return ResponseBody.fromString(
      jsonEncode(r.$2),
      r.$1,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        'x-request-id': ['req_hdr'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

(int, Object) err(int s, String code, {bool retryable = false, int? after}) => (
  s,
  {
    'success': false,
    'error': {
      'code': code,
      'message': 'Server says no',
      'retryable': retryable,
      'retry_after': after,
      'request_id': 'req_42',
    },
  },
);

DioClient client(_A a) {
  final c = DioClient('http://x/', dio: Dio(), interceptors: const []);
  c.dio.httpClientAdapter = a; // after: debug builds swap the adapter
  return c;
}

void main() {
  tearDown(() => ApiRetryPrompt.override = null);

  test(
    'retryable error: prompt, Retry resends the same request and succeeds',
    () async {
      final a = _A([
        err(503, 'SERVICE_UNAVAILABLE', retryable: true),
        (200, {'ok': 1}),
      ]);
      var asked = 0;
      ApiRetryPrompt.override = (e) async {
        asked++;
        expect(e.canonicalCode, 'SERVICE_UNAVAILABLE');
        return true;
      };
      final r = await client(a).post(
        'p',
        data: {'a': 1},
        options: Options(headers: {'Idempotency-Key': 'k1'}),
      );
      expect(r.statusCode, 200);
      expect(asked, 1);
      expect(a.seen.map((o) => o.headers['Idempotency-Key']), ['k1', 'k1']);
    },
  );

  test('Cancel rethrows the original error', () async {
    final a = _A([err(503, 'SERVICE_UNAVAILABLE', retryable: true)]);
    ApiRetryPrompt.override = (_) async => false;
    await expectLater(client(a).get('p'), throwsA(isA<DioException>()));
    expect(a.seen.length, 1);
  });

  test('non-retryable: no prompt', () async {
    final a = _A([err(422, 'INSUFFICIENT_STOCK')]);
    ApiRetryPrompt.override = (_) async => fail('must not prompt');
    await expectLater(client(a).get('p'), throwsA(isA<DioException>()));
  });

  test('silent and multipart never prompt', () async {
    final a = _A([err(503, 'SERVICE_UNAVAILABLE', retryable: true)]);
    ApiRetryPrompt.override = (_) async => fail('must not prompt');
    await expectLater(
      client(a).get('p', options: Options(extra: {kSilentFailure: true})),
      throwsA(isA<DioException>()),
    );
    await expectLater(
      client(a).post('p', data: FormData()),
      throwsA(isA<DioException>()),
    );
  });

  test('after-class error carries retry_after to the prompt', () async {
    final a = _A([
      err(429, 'RATE_LIMITED', retryable: true, after: 7),
      (200, {}),
    ]);
    int? seenAfter;
    ApiRetryPrompt.override = (e) async {
      seenAfter = e.retryAfter;
      return true;
    };
    expect((await client(a).get('p')).statusCode, 200);
    expect(seenAfter, 7);
  });

  test('handler message is the server text, with NO code appended', () async {
    final a = _A([err(422, 'INSUFFICIENT_STOCK')]);
    final r = await RequestHandler(
      client(a),
    ).handleGetRequest<bool>('p', (_) => true);
    final msg = r.fold((l) => l, (_) => null)!;
    expect(msg, 'Server says no');
    // The support line stays available for a labelled Details row.
    expect(ApiErrorTrace.detailsLine, 'INSUFFICIENT_STOCK · req_42');
  });

  test('offline: catalog text, never Dio text; generic when unresolved', () {
    final e = ApiError.fromDioException(
      DioException(
        requestOptions: RequestOptions(),
        type: DioExceptionType.connectionError,
        message: 'The connection errored: SocketException http://10.0.0.1',
      ),
    );
    expect(e.message, isNull);
    expect(e.userMessage, ErrorCatalog.fallbackEn);
    ApiError.fallbackResolver = (x) => 'no connection (${x.canonicalCode})';
    addTearDown(() => ApiError.fallbackResolver = null);
    expect(e.userMessage, 'no connection (NETWORK_UNAVAILABLE)');
  });

  test('handler: non-envelope failure and parse errors are generic', () async {
    ApiError.fallbackResolver = (_) => 'localised generic';
    addTearDown(() => ApiError.fallbackResolver = null);
    final a = _A([(502, {})]);
    final h = RequestHandler(client(a));
    final bad = await h.handleGetRequest<bool>('p', (_) => true);
    expect(bad.fold((l) => l, (_) => null), 'localised generic');
    final ok = _A([
      (200, {'x': 1}),
    ]);
    final parse = await RequestHandler(client(ok)).handleGetRequest<bool>(
      'p',
      (_) => throw const FormatException('Unexpected character at 0'),
    );
    expect(parse.fold((l) => l, (_) => null), 'localised generic');
  });

  test('handler: a cancelled call is silent (Left(null))', () async {
    final a = _A([(200, {})]);
    final t = CancelToken()..cancel();
    final r = await RequestHandler(
      client(a),
    ).handleGetRequest<bool>('p', (_) => true, cancelToken: t);
    expect(r.isLeft(), isTrue);
    expect(r.fold((l) => l, (_) => 'x'), isNull);
  });

  test('retryCountdown ticks down to zero', () async {
    final e = ApiError(retryAfter: 2, retryable: true, code: 'X');
    expect(await retryCountdown(e).toList(), [2, 1, 0]);
    expect(await retryCountdown(const ApiError()).toList(), isEmpty);
  });

  test('withDetails still renders for logs', () {
    final e = ApiError.fromDioException(
      DioException(
        requestOptions: RequestOptions(),
        type: DioExceptionType.connectionError,
      ),
    );
    expect(e.withDetails('Offline'), 'Offline\n(NETWORK_UNAVAILABLE)');
  });

  test('non-envelope body falls back to HTTP status in details', () {
    final e = ApiError.fromResponse(
      Response(
        requestOptions: RequestOptions(),
        statusCode: 502,
        data: '<html>',
      ),
    );
    expect(e.detailsLine, 'HTTP 502');
  });
}
