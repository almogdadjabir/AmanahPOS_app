import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:amana_pos/config/environment/environment.dart';
import 'package:flutter/foundation.dart';

import 'contract/api_error.dart';
import 'contract/api_retry_prompt.dart';

/// [Options.extra] flag: a background call that must never open a dialog.
const String kSilentFailure = '__silentFailure';

const _defaultConnectTimeout = Duration(seconds: 30);
const _defaultReceiveTimeout = Duration(seconds: 30);

class DioClient {
  final String baseUrl;

  Dio dio;

  List<Interceptor> interceptors;

  DioClient(this.baseUrl, {required this.dio, required this.interceptors}) {
    dio = dio;

    if (kDebugMode && debugProxy.isNotEmpty) {
      /// setting proxy for reflecting network calls in Proxy man.
      dio.httpClientAdapter = IOHttpClientAdapter(
        createHttpClient: () {
          final client = HttpClient();
          client.badCertificateCallback =
              (X509Certificate cert, String host, int port) {
                return true;
              };
          // Config the client.
          // client.findProxy = (uri) {
          //   return 'PROXY $debugProxy';
          // };
          return client;
        },
      );
      //========end Proxy config==============
    }
    dio
      ..options.baseUrl = baseUrl
      ..options.connectTimeout = _defaultConnectTimeout
      ..options.receiveTimeout = _defaultReceiveTimeout
      ..options.receiveDataWhenStatusError = true
      ..httpClientAdapter;
    if (interceptors.isNotEmpty) {
      dio.interceptors.addAll(interceptors);
    }
    if (kDebugMode) {
      dio.interceptors.add(
        LogInterceptor(
          responseBody: true,
          error: true,
          requestHeader: true,
          responseHeader: true,
          request: true,
          requestBody: true,
        ),
      );
    }
  }

  Future<Response> get(
    String uri, {
    Map<String, dynamic>? queryParameters,
    data,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    return _withUserRetry(
      () => dio.get(
        uri,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onReceiveProgress: onReceiveProgress,
      ),
      options: options,
      data: data,
    );
  }

  Future<Response> post(
    String uri, {
    data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    return _withUserRetry(
      () => dio.post(
        uri,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      ),
      options: options,
      data: data,
    );
  }

  Future<Response> put(
    String uri, {
    data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    return _withUserRetry(
      () => dio.put(
        uri,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      ),
      options: options,
      data: data,
    );
  }

  Future<Response> patch(
    String uri, {
    data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    return _withUserRetry(
      () => dio.patch(
        uri,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      ),
      options: options,
      data: data,
    );
  }

  Future<Response> delete(
    String uri, {
    data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    return _withUserRetry(
      () => dio.delete(
        uri,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      ),
      options: options,
      data: data,
    );
  }

  Future<Response> fetch(RequestOptions requestOptions) async {
    return _withUserRetry(
      () => dio.fetch(requestOptions),
      options: Options(extra: requestOptions.extra),
      data: requestOptions.data,
    );
  }

  /// When a request still fails with a retryable error after the automatic
  /// retries, ask the user and, on Retry, send the SAME request again (same
  /// headers, so the same Idempotency-Key). Silent calls and bodies that
  /// cannot be re-sent (multipart) fail straight through.
  Future<Response> _withUserRetry(
    Future<Response> Function() send, {
    Options? options,
    Object? data,
  }) async {
    while (true) {
      try {
        return await send();
      } on DioException catch (e) {
        final silent = options?.extra?[kSilentFailure] == true;
        if (silent || data is FormData || e.type == DioExceptionType.cancel) {
          rethrow;
        }
        final api = ApiError.fromDioException(e);
        final cls = api.retryClass;
        if (cls != RetryClass.after && cls != RetryClass.backoff) rethrow;
        if (!await ApiRetryPrompt.ask(api)) rethrow;
      }
    }
  }
}
