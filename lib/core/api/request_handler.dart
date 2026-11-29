import 'package:amana_pos/core/network/app_interceptors.dart';
import 'package:amana_pos/core/network/contract/api_error.dart';
import 'package:amana_pos/core/network/contract/idempotency.dart';
import 'package:amana_pos/core/network/dio_client.dart';
import 'package:amana_pos/core/network/multipart_file_extended.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';

class RequestHandler {
  RequestHandler(this.dioClient, {this.idempotency, this.offlineMessage});

  /// Cached-catalog text for NETWORK_UNAVAILABLE (null = not cached yet).
  final String? Function()? offlineMessage;
  final DioClient dioClient;
  final IdempotencyKeyStore? idempotency;

  Future<Either<String?, T>> handleGetRequest<T>(
    String path,
    T Function(dynamic) fromJson, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    bool silent = false,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await dioClient.get(
        path,
        data: data,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
        options: Options(
          headers: headers ?? {'Content-Type': 'application/json'},
          extra: {if (silent) kSilentFailure: true},
        ),
      );

      if (response.statusCode == 200) {
        return Right(fromJson(response.data));
      } else {
        return Left(_genericMessage());
      }
    } on DioException catch (e) {
      if (_isSilent(e)) return const Left(null);
      return Left(_handleDioError(e, 'GET $path'));
    } catch (e) {
      return Left(_unexpected(e, 'GET $path'));
    }
  }

  Future<Either<String?, T>> handlePostRequest<T>(
    String path,
    T Function(dynamic) fromJson, {
    dynamic data,
    Map<String, dynamic>? headers,
    ProgressCallback? onSendProgress,
    ResponseType? responseType,
    bool idempotent = false,
    bool silent = false,
    CancelToken? cancelToken,
  }) async {
    String? intent;
    try {
      final isMultipart = data is FormData;

      final options = Options(
        headers: {
          ...(headers ??
              {if (!isMultipart) 'Content-Type': 'application/json'}),
        },
        contentType: isMultipart ? 'multipart/form-data' : null,
        responseType: responseType ?? ResponseType.json,
        extra: {if (silent) kSilentFailure: true},
      );

      // One key per user intent, persisted BEFORE the send, reused on every
      // retry of the same payload (contract section 8).
      final store = idempotency;
      if (idempotent && store != null && !isMultipart) {
        intent = IdempotencyKeyStore.intentFor(path, data);
        options.headers![IdempotencyKeyStore.header] = await store.keyFor(
          intent,
        );
      }

      options.extra ??= {};

      if (data is FormData) {
        options.extra!['__formDataBackup'] = await _extractFormData(data);
      }

      final response = await dioClient.post(
        path,
        data: data,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
      );

      if (intent != null &&
          IdempotencyKeyStore.endsIntent(response: response)) {
        await _completeIntent(intent);
      }
      if (response.statusCode == 200 || response.statusCode == 201) {
        // An `Idempotent-Replayed: true` body is the stored result of the
        // first attempt: success, handled exactly like a first success.
        return Right(fromJson(response.data));
      } else {
        return Left(_genericMessage());
      }
    } on DioException catch (e) {
      if (intent != null && IdempotencyKeyStore.endsIntent(error: e)) {
        await _completeIntent(intent);
      }
      if (_isSilent(e)) return const Left(null);
      return Left(_handleDioError(e, 'POST $path'));
    } catch (e) {
      return Left(_unexpected(e, 'POST $path'));
    }
  }

  Future<void> _completeIntent(String intent) async {
    try {
      await idempotency?.complete(intent);
    } catch (_) {
      // A failed cleanup must not turn a finished request into an error.
    }
  }

  Future<Either<String?, T>> handlePutRequest<T>(
    String path,
    T Function(dynamic) fromJson, {
    dynamic data,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
  }) async {
    try {
      final isMultipart = data is FormData;

      final options = Options(
        headers:
            headers ?? {if (!isMultipart) 'Content-Type': 'application/json'},
        contentType: isMultipart ? 'multipart/form-data' : null,
      );

      options.extra ??= {};

      if (data is FormData) {
        options.extra!['__formDataBackup'] = await _extractFormData(data);
      }

      final response = await dioClient.put(
        path,
        data: data,
        options: options,
        cancelToken: cancelToken,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return Right(fromJson(response.data));
      } else {
        return Left(_genericMessage());
      }
    } on DioException catch (e) {
      if (_isSilent(e)) return const Left(null);
      return Left(_handleDioError(e, 'PUT $path'));
    } catch (e) {
      return Left(_unexpected(e, 'PUT $path'));
    }
  }

  Future<Either<String?, T>> handlePatchRequest<T>(
    String path,
    T Function(dynamic) fromJson, {
    dynamic data,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
  }) async {
    try {
      final isMultipart = data is FormData;

      final options = Options(
        headers:
            headers ?? {if (!isMultipart) 'Content-Type': 'application/json'},
        contentType: isMultipart ? 'multipart/form-data' : null,
      );
      options.extra ??= {};

      if (data is FormData) {
        options.extra!['__formDataBackup'] = await _extractFormData(data);
      }

      final response = await dioClient.patch(
        path,
        data: data,
        options: options,
        cancelToken: cancelToken,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return Right(fromJson(response.data));
      } else {
        return Left(_genericMessage());
      }
    } on DioException catch (e) {
      if (_isSilent(e)) return const Left(null);
      return Left(_handleDioError(e, 'PATCH $path'));
    } catch (e) {
      return Left(_unexpected(e, 'PATCH $path'));
    }
  }

  Future<Either<String?, List<T>>> handleGetRequestList<T>(
    String path,
    T Function(dynamic) fromJson, {
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await dioClient.get(path, cancelToken: cancelToken);

      if (response.statusCode == 200) {
        List<T> data = (response.data as List)
            .map((item) => fromJson(item))
            .toList();
        return Right(data);
      } else {
        return Left(_genericMessage());
      }
    } on DioException catch (e) {
      if (_isSilent(e)) return const Left(null);
      return Left(_handleDioError(e, 'GET $path'));
    } catch (e) {
      return Left(_unexpected(e, 'GET $path'));
    }
  }

  Future<Either<String?, T>> handleDeleteRequest<T>(
    String path,
    T Function(dynamic) fromJson, {
    dynamic data,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await dioClient.delete(
        path,
        data: data,
        cancelToken: cancelToken,
        options: headers != null
            ? Options(headers: headers)
            : Options(headers: {'Content-Type': 'application/json'}),
      );

      if (response.statusCode == 200) {
        return Right(fromJson(response.data));
      } else {
        return Left(_genericMessage());
      }
    } on DioException catch (e) {
      if (_isSilent(e)) return const Left(null);
      return Left(_handleDioError(e, 'DELETE $path'));
    } catch (e) {
      return Left(_unexpected(e, 'DELETE $path'));
    }
  }

  Future<Either<String?, List<T>>> fetchDataList<T>(
    String path,
    T Function(Map<String, dynamic>) fromJson, {
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await dioClient.get(path, cancelToken: cancelToken);

      if (response.statusCode == 200) {
        List<T> data = (response.data as List)
            .map((item) => fromJson(item as Map<String, dynamic>))
            .toList();
        return Right(data);
      } else {
        return Left(_genericMessage());
      }
    } on DioException catch (e) {
      if (_isSilent(e)) return const Left(null);
      return Left(_handleDioError(e, 'GET $path'));
    } catch (e) {
      return Left(_unexpected(e, 'GET $path'));
    }
  }

  /// A screen left (CancelToken) or a dead session: nothing to tell the user.
  bool _isSilent(DioException e) =>
      AppInterceptors.isSessionExpiredError(e) ||
      e.type == DioExceptionType.cancel;

  /// Localised generic line (cached catalog, else English default).
  String _genericMessage() => const ApiError().userMessage;

  /// A non-Dio failure (a parse error in `fromJson`, a bad cast): never show
  /// the exception text.
  String _unexpected(Object e, String context) {
    if (kDebugMode) debugPrint('[RequestHandler] $context: $e');
    return _genericMessage();
  }

  /// The user-facing text of a failed call, with NO code, status or request
  /// id appended: the server's localised message wins online, the cached
  /// catalog renders offline. The support line stays in [ApiErrorTrace].
  String _handleDioError(DioException e, String context) {
    final api = ApiError.fromDioException(e);
    ApiErrorTrace.record(api);

    final shown = api.displayMessage;
    if (shown != null && shown.isNotEmpty) return shown;

    // Legacy flat bodies ({detail}, {readable_message}).
    final readable = _extractReadableMessage(e.response?.data);
    if (readable != null) return readable;

    if (api.isNetwork) {
      final offline = offlineMessage?.call();
      if (offline != null && offline.isNotEmpty) return offline;
    }
    return api.userMessage;
  }

  String? _extractReadableMessage(dynamic data) {
    if (data is! Map) return null;

    // ── New format: { "error": { "message": "...", "details": { "phone": ["..."] } } } ──
    final errorObj = data['error'];
    if (errorObj is Map) {
      // Try field-level details first — more specific
      final details = errorObj['details'];
      if (details is Map && details.isNotEmpty) {
        final firstField = details.values.first;
        if (firstField is List && firstField.isNotEmpty) {
          return firstField.first.toString();
        }
      }
      // Fall back to top-level error message
      final msg = errorObj['message']?.toString().trim();
      if (msg != null && msg.isNotEmpty) return msg;
    }

    // ── Legacy flat format ──
    const fields = ['readable_message', 'detail', 'title', 'message'];
    for (final field in fields) {
      final value = data[field]?.toString().trim();
      if (value != null && value.isNotEmpty) return value;
    }

    return null;
  }

  Future<List<Map<String, dynamic>>> _extractFormData(FormData formData) async {
    final backup = <Map<String, dynamic>>[];

    for (final field in formData.fields) {
      backup.add({'type': 'field', 'name': field.key, 'value': field.value});
    }

    for (final f in formData.files) {
      final file = f.value;
      if (file is! ExtendedMultipartFile) {
        throw Exception(
          'Please use ExtendedMultipartFile to avoid finalize issues',
        );
      }

      backup.add({
        'type': 'file',
        'name': f.key,
        'filename': file.filename,
        'contentType': file.contentType?.toString(),
        'filePath': file.filePath,
        'bytes': file.rawBytes,
      });
    }

    return backup;
  }
}
