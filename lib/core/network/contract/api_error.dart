import 'dart:convert';

import 'package:dio/dio.dart';

import 'error_catalog.dart';

/// Retry classes of the API error contract (doc section 3).
enum RetryClass { never, after, reauth, backoff }

class FieldError {
  const FieldError({required this.field, this.code, required this.message});
  final String field;
  final String? code;
  final String message;
}

/// The one parsed form of a failed API call (doc sections 2, 4, 6).
///
/// Branch on [canonicalCode], never on the HTTP status or [message]. The
/// status is only a last-resort hint when the body is not an envelope at all
/// (proxy page, empty 502).
class ApiError {
  const ApiError({
    this.code,
    this.type,
    this.message,
    this.params = const {},
    this.retryable = false,
    this.retryAfter,
    this.action,
    this.fields,
    this.details,
    this.requestId,
    this.statusCode,
    this.isNetwork = false,
    this.isReplayed = false,
  });

  /// Catalog lookup (set at startup). The catalog holds the full retry class
  /// and default delay; the envelope only says retryable or not.
  static CatalogEntry? Function(String code)? catalogEntry;

  /// Registry code generated locally when there is no server response.
  static const networkCode = 'NETWORK_UNAVAILABLE';

  /// Localised text for an error that carries no server `message` (offline,
  /// timeout, proxy page). Set at startup from the cached catalog; unset in
  /// tests, where [userMessage] falls back to the English catalog default.
  static String Function(ApiError error)? fallbackResolver;

  final String? code;
  final String? type;
  final String? message;
  final Map<String, dynamic> params;
  final bool retryable;
  final int? retryAfter;
  final String? action;
  final List<FieldError>? fields;
  final Map<String, List<String>>? details;
  final String? requestId;
  final int? statusCode;

  /// No response at all (offline, timeout, DNS, TLS).
  final bool isNetwork;
  final bool isReplayed;

  /// Legacy lowercase sync codes and renamed codes mapped to the registry
  /// code (doc sections 4 and 7).
  static const Map<String, String> _legacy = {
    'token_expired': 'TOKEN_EXPIRED',
    'token_invalid': 'TOKEN_INVALID',
    'account_disabled': 'ACCOUNT_INACTIVE',
    'device_revoked': 'DEVICE_REVOKED',
    'PARSE_ERROR': 'MALFORMED_REQUEST',
    'THROTTLED': 'RATE_LIMITED',
  };

  /// Seconds to wait: the server value, else the catalog default.
  int? get effectiveRetryAfter {
    if (retryAfter != null) return retryAfter;
    final c = canonicalCode;
    return c == null ? null : catalogEntry?.call(c)?.defaultRetryAfter;
  }

  String? get canonicalCode {
    if (isNetwork) return networkCode;
    final c = code;
    if (c == null) return null;
    return _legacy[c] ?? _legacy[c.toLowerCase()] ?? c;
  }

  bool get isTokenExpired => canonicalCode == 'TOKEN_EXPIRED';
  bool get isTokenInvalid => canonicalCode == 'TOKEN_INVALID';
  bool get isAccountInactive => canonicalCode == 'ACCOUNT_INACTIVE';
  bool get isDeviceRevoked => canonicalCode == 'DEVICE_REVOKED';
  bool get isNotAuthenticated => canonicalCode == 'NOT_AUTHENTICATED';
  bool get isKeyReused => canonicalCode == 'IDEMPOTENCY_KEY_REUSED';

  /// The session cannot be saved by a refresh: sign out.
  bool get isSessionDead => isTokenInvalid || isAccountInactive;

  static const _reauthCodes = {
    'TOKEN_EXPIRED',
    'NOT_AUTHENTICATED',
    'STEP_UP_REQUIRED',
  };

  RetryClass get retryClass {
    if (isNetwork) return RetryClass.backoff;
    final c = canonicalCode;
    if (c != null && _reauthCodes.contains(c)) return RetryClass.reauth;
    final entry = c == null ? null : catalogEntry?.call(c);
    if (entry != null) {
      switch (entry.retryClass) {
        case 'after':
          return RetryClass.after;
        case 'backoff':
          return RetryClass.backoff;
        case 'reauth':
          return RetryClass.reauth;
        case 'never':
          return RetryClass.never;
      }
    }
    if (code != null || type != null) {
      if (!retryable) return RetryClass.never;
      return retryAfter != null ? RetryClass.after : RetryClass.backoff;
    }
    // Not an envelope: only now is the status a hint.
    final s = statusCode;
    if (s != null && (s >= 500 || s == 408)) return RetryClass.backoff;
    if (s == 429) return RetryClass.after;
    return RetryClass.never;
  }

  /// Structured field errors; falls back to the legacy flat `details`.
  List<FieldError> get fieldErrors {
    final f = fields;
    if (f != null && f.isNotEmpty) return f;
    final d = details;
    if (d == null) return const [];
    return [
      for (final e in d.entries)
        for (final m in e.value) FieldError(field: e.key, message: m),
    ];
  }

  /// Text to show, from the server only: every distinct field message of a
  /// validation failure (one per line, more specific than the generic
  /// [message]), else [message].
  String? get displayMessage {
    final lines = <String>[];
    for (final f in fieldErrors) {
      final t = f.message.trim();
      if (t.isNotEmpty && !lines.contains(t)) lines.add(t);
    }
    return lines.isEmpty ? message : lines.join('\n');
  }

  /// The one text a screen may show for this failure, never null and never a
  /// raw exception, status code or error code: the server's localised
  /// message when there is one (online), else the cached catalog text for
  /// [canonicalCode] (NETWORK_UNAVAILABLE offline), else a generic line.
  String get userMessage {
    final shown = displayMessage;
    if (shown != null && shown.trim().isNotEmpty) return shown;
    try {
      final r = fallbackResolver?.call(this);
      if (r != null && r.trim().isNotEmpty) return r;
    } catch (_) {}
    return ErrorCatalog.fallbackEn;
  }

  /// Support line "CODE · request id" for a labelled "Details" row of a
  /// dialog or a bug report. Never append it to the message text: that is
  /// how raw codes such as "(limit_exceeded)" reached users. A failure with
  /// no response is labelled NETWORK_UNAVAILABLE.
  String? get detailsLine {
    if (isNetwork) return networkCode;
    final parts = [canonicalCode, requestId].whereType<String>().toList();
    if (parts.isEmpty && statusCode != null) return 'HTTP $statusCode';
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// [message] with the details line appended. Not for user-facing text (see
  /// [detailsLine]); kept for logs and bug reports.
  String withDetails(String message) {
    final d = detailsLine;
    return d == null ? message : '$message\n($d)';
  }

  static ApiError fromDioException(DioException e) {
    final r = e.response;
    if (r != null) return fromResponse(r);
    // Only transient transport failures are "network" (backoff); a bad
    // certificate, cancel or request-build error will fail again.
    final transient =
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError;
    // `e.message` is Dio's English debug text (URL, socket error, "Session
    // refresh failed transiently"): never user copy, so it is not kept.
    return ApiError(isNetwork: transient);
  }

  static ApiError fromResponse(Response r) {
    final headers = r.headers;
    final headerRequestId = headers.value('x-request-id');
    final headerRetry = int.tryParse(headers.value('retry-after') ?? '');
    final replayed =
        headers.value('idempotent-replayed')?.toLowerCase() == 'true';

    var data = r.data;
    if (data is String) {
      try {
        data = jsonDecode(data);
      } catch (_) {}
    }
    final err = data is Map ? data['error'] : null;
    if (err is! Map) {
      return ApiError(
        statusCode: r.statusCode,
        requestId: headerRequestId,
        retryAfter: headerRetry,
        isReplayed: replayed,
      );
    }

    final retryAfter = _int(err['retry_after']) ?? headerRetry;
    return ApiError(
      // Pairing endpoints keep a lowercase legacy `code` plus `error_code`
      // holding the registry code (doc section 6): prefer the registry one.
      code: _str(err['error_code']) ?? _str(err['code']),
      type: _str(err['type']),
      message: _str(err['message']),
      params: err['params'] is Map
          ? Map<String, dynamic>.from(err['params'] as Map)
          : const {},
      retryable: err['retryable'] == true,
      retryAfter: retryAfter,
      action: _str(err['action']),
      fields: _fields(err['fields']),
      details: _details(err['details']),
      requestId: _str(err['request_id']) ?? headerRequestId,
      statusCode: r.statusCode,
      isReplayed: replayed,
    );
  }

  static String? _str(Object? v) {
    final s = v?.toString().trim();
    return (s == null || s.isEmpty) ? null : s;
  }

  static int? _int(Object? v) {
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '');
  }

  static List<FieldError>? _fields(Object? v) {
    if (v is! List) return null;
    return [
      for (final i in v)
        if (i is Map)
          FieldError(
            field: i['field']?.toString() ?? '',
            code: _str(i['code']),
            message: i['message']?.toString() ?? '',
          ),
    ];
  }

  static Map<String, List<String>>? _details(Object? v) {
    if (v is! Map) return null;
    return {
      for (final e in v.entries)
        e.key.toString(): e.value is List
            ? [for (final m in e.value as List) m.toString()]
            : [e.value.toString()],
    };
  }
}

/// Last server error seen, for bug reports. Holds only the code and request
/// id (never message bodies, tokens, OTPs, PINs or phone numbers).
class ApiErrorTrace {
  static String? lastCode;
  static String? lastRequestId;

  static void record(ApiError e) {
    // Keep the last real server error: a later timeout must not erase it.
    if (e.requestId == null && e.code == null) return;
    lastCode = e.canonicalCode;
    lastRequestId = e.requestId;
  }

  /// "code · request id" line for an error dialog's details row.
  static String? get detailsLine {
    if (lastRequestId == null) return null;
    return [if (lastCode != null) lastCode, lastRequestId].join(' · ');
  }
}
