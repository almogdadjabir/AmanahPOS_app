import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';

import 'api_error.dart';

/// Automatic retry for the `after` and `backoff` classes (doc section 3),
/// implemented once. `never` and `reauth` pass through untouched (reauth is
/// owned by AppInterceptors: refresh once, replay once).
///
/// A request is replayed only when that cannot apply it twice: GET/HEAD, a
/// request carrying an `Idempotency-Key`, or a server refusal of class
/// `after` (nothing ran). Anything else is surfaced so the caller keeps the
/// user's work queued.
class ApiRetryInterceptor extends Interceptor {
  ApiRetryInterceptor(
    this._dio, {
    this.maxServerTries = 5,
    this.maxNetworkTries = 3,
    this.maxAutoWait = const Duration(seconds: 60),
    Random? random,
    Future<void> Function(Duration)? sleep,
    this.isOnline,
  }) : _random = random ?? Random(),
       _sleep = sleep ?? Future<void>.delayed;

  static const attemptKey = '__retryAttempt';

  /// Milliseconds already slept for this request across all its retries.
  static const waitedKey = '__retryWaitedMs';

  /// Set on a request to opt out of automatic retry.
  static const noRetryKey = '__noRetry';

  final Dio _dio;

  /// When it says the device is offline, a response-less failure is not
  /// retried here (it would only delay the offline fallback); the user's
  /// Retry button handles it once the network is back.
  final Future<bool> Function()? isOnline;
  final int maxServerTries;
  final int maxNetworkTries;
  final Duration maxAutoWait;
  final Random _random;
  final Future<void> Function(Duration) _sleep;

  /// 1s, 2s, 4s, 8s ... capped at 30s, with jitter in [50%, 100%].
  Duration backoff(int retryIndex) {
    final base = min(30, 1 << min(retryIndex, 5));
    final jittered = base * (0.5 + _random.nextDouble() * 0.5);
    return Duration(milliseconds: (jittered * 1000).round());
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final opts = err.requestOptions;
    if (err.type == DioExceptionType.cancel ||
        opts.extra[noRetryKey] == true ||
        opts.data is FormData ||
        opts.path.contains('auth/token/refresh')) {
      return handler.next(err);
    }

    final api = ApiError.fromDioException(err);
    ApiErrorTrace.record(api);
    final cls = api.retryClass;
    if (cls != RetryClass.after && cls != RetryClass.backoff) {
      return handler.next(err);
    }
    if (!_safeToReplay(opts, cls)) return handler.next(err);

    if (api.isNetwork && isOnline != null && !await isOnline!()) {
      return handler.next(err);
    }

    final tried = (opts.extra[attemptKey] as int?) ?? 0;
    final maxTries = api.isNetwork ? maxNetworkTries : maxServerTries;
    if (tried + 1 >= maxTries) return handler.next(err);

    final wait = api.effectiveRetryAfter != null
        ? Duration(seconds: api.effectiveRetryAfter!)
        : backoff(tried);
    // A long cooldown (OTP, lockout) belongs to the UI countdown, not to a
    // request that silently hangs. The budget is for the whole request, not
    // per retry: 5 tries x 60s would hang a spinner for 5 minutes.
    final waited = Duration(milliseconds: (opts.extra[waitedKey] as int?) ?? 0);
    if (waited + wait > maxAutoWait) return handler.next(err);

    await _sleep(wait);
    // The screen may have left (CancelToken) while this request slept.
    if (opts.cancelToken?.isCancelled ?? false) return handler.next(err);
    opts.extra[waitedKey] = (waited + wait).inMilliseconds;
    opts.extra[attemptKey] = tried + 1;
    try {
      handler.resolve(await _dio.fetch<dynamic>(opts));
    } on DioException catch (e) {
      handler.reject(e);
    }
  }

  bool _safeToReplay(RequestOptions o, RetryClass cls) {
    if (cls == RetryClass.after) return true; // the server refused it
    final m = o.method.toUpperCase();
    if (m == 'GET' || m == 'HEAD') return true;
    return o.headers.keys.any((k) => k.toLowerCase() == 'idempotency-key');
  }
}
