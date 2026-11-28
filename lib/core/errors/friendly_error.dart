import 'dart:async';
import 'dart:io';

import 'package:amana_pos/core/network/contract/api_headers_interceptor.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';

String friendlyError(Object? error) {
  if (error is String) {
    final trimmed = error.trim();
    return trimmed.isEmpty ? _kGeneric : trimmed;
  }

  if (error is SocketException) return _kNoInternet;
  if (error is TimeoutException) return _kTimeout;

  if (error is DioException) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return _kTimeout;
      case DioExceptionType.connectionError:
        return _kNoInternet;
      case DioExceptionType.badCertificate:
        return _kGeneric;
      case DioExceptionType.cancel:
        return _kGeneric;
      case DioExceptionType.badResponse:
        // Prefer a clean message the server sent us; otherwise stay generic.
        return _serverMessage(error.response?.data) ??
            _statusMessage(error.response?.statusCode);
      case DioExceptionType.unknown:
        // `unknown` is frequently a wrapped SocketException (offline).
        if (error.error is SocketException) return _kNoInternet;
        return _kGeneric;
    }
  }

  if (error is FormatException) return _kGeneric;

  return _kGeneric;
}

/// The user's language (the one sent as Accept-Language), without a
/// BuildContext: blocs build these messages.
AppLocalizations get _t => lookupAppLocalizations(
  Locale(ApiHeadersInterceptor.lastLanguage == 'ar' ? 'ar' : 'en'),
);

String get _kGeneric => _t.errorGenericTryAgain;
String get _kNoInternet => _t.errNoInternet;
String get _kTimeout => _t.errTimeout;

String _statusMessage(int? statusCode) {
  switch (statusCode) {
    case 403:
      // Role check on the backend (e.g. a cashier refunding): not a dead
      // session. The server's own message is preferred upstream.
      return _t.errForbidden;
    case 401:
      return _t.errSessionExpired;
    case 404:
      return _t.errNotFound;
    case 408:
      return _kTimeout;
    case 409:
      return _t.errConflict;
    case 429:
      return _t.errTooMany;
    case 500:
    case 502:
    case 503:
    case 504:
      return _t.errServerTrouble;
    default:
      return _kGeneric;
  }
}

String? _serverMessage(dynamic data) {
  if (data is! Map) return null;

  // New format: { "error": { "message": "...", "details": { "field": ["..."] } } }
  final errorObj = data['error'];
  if (errorObj is Map) {
    final details = errorObj['details'];
    if (details is Map && details.isNotEmpty) {
      final firstField = details.values.first;
      if (firstField is List && firstField.isNotEmpty) {
        final msg = firstField.first?.toString().trim();
        if (msg != null && msg.isNotEmpty) return msg;
      }
    }
    final msg = errorObj['message']?.toString().trim();
    if (msg != null && msg.isNotEmpty) return msg;
  }

  // Legacy flat shapes.
  const fields = ['readable_message', 'detail', 'title', 'message'];
  for (final field in fields) {
    final value = data[field]?.toString().trim();
    if (value != null && value.isNotEmpty) return value;
  }

  return null;
}
