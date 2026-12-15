import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'sync_state_store.dart';
import 'wire_device_id.dart';

/// Best-effort `POST api/v1/sync/devices/` so the server knows this device
/// (revocation, last-seen, wake-up pushes).
///
/// * only when the server advertises the `devices` capability;
/// * once per distinct (user, tenant, app version, FCM token) signature:
///   first run, after each login as another user/tenant, after an update or
///   a new FCM token; a failure stores nothing, so the next start retries;
/// * never throws, never blocks: callers fire and forget.
///
/// Uses the sync Dio (headers only via `SyncAuthInterceptor`: bearer,
/// X-Tenant-ID, X-Device-ID; no refresh, no logout, no retry).
class SyncDeviceRegistrar {
  SyncDeviceRegistrar({
    required Dio dio,
    required SyncStateStore state,
    required Future<Set<String>> Function() capabilities,
    required Future<String> Function() appVersion,
    required String platform,
    required String name,
    Future<String> Function()? nameProvider,
    Future<String?> Function()? fcmToken,
    this.onDeviceRevoked,
    Duration timeout = const Duration(seconds: 15),
  }) : _dio = dio,
       _state = state,
       _capabilities = capabilities,
       _appVersion = appVersion,
       _platform = platform,
       _name = name,
       _nameProvider = nameProvider,
       _fcmToken = fcmToken,
       _timeout = timeout;

  static const String path = 'api/v1/sync/devices/';
  static const String capability = 'devices';

  final Dio _dio;
  final SyncStateStore _state;
  final Future<Set<String>> Function() _capabilities;
  final Future<String> Function() _appVersion;
  final String _platform;
  final String _name;

  /// The phone's marketing name (same as login / push). [_name] is only the
  /// fallback when it is missing or fails.
  final Future<String> Function()? _nameProvider;
  final Future<String?> Function()? _fcmToken;
  final Duration _timeout;

  Future<bool>? _inFlight;

  /// The owner of THIS business removed the phone (401 `device_revoked`):
  /// the session must end like any other revoke (same policy as a revoke
  /// answered by push / pull).
  final Future<void> Function()? onDeviceRevoked;

  /// Logout: forget the stored signature so the next sign-in registers again.
  Future<void> reset() => _state.clearDeviceRegistration();

  /// Returns true when the device is (now or already) registered under the
  /// current signature. [userKey] identifies the signed-in user + tenant.
  Future<bool> registerIfNeeded({String userKey = ''}) {
    return _inFlight ??= _register(
      userKey,
    ).whenComplete(() => _inFlight = null);
  }

  Future<String> _resolveName() async {
    try {
      final n = (await _nameProvider?.call())?.trim() ?? '';
      if (n.isNotEmpty) return n;
    } catch (_) {}
    return _name;
  }

  Future<bool> _register(String userKey) async {
    try {
      final caps = await _capabilities();
      if (!caps.contains(capability)) return false;

      final deviceId = await _state.deviceId();
      final version = await _safe(_appVersion) ?? '';
      final fcm = _fcmToken == null ? null : await _safe(_fcmToken);
      final name = _clip(await _resolveName(), 120);
      final platform = _clip(_platform, 20);
      final appVersion = _clip(version, 30);

      final signature = sha256
          .convert(
            utf8.encode(
              [
                userKey,
                deviceId,
                name,
                platform,
                appVersion,
                fcm ?? '',
              ].join('|'),
            ),
          )
          .toString();
      if (await _state.deviceRegistration() == signature) return true;

      final res = await _dio.post<dynamic>(
        path,
        data: {
          'device_id': wireDeviceId(deviceId),
          'name': name,
          'platform': platform,
          'app_version': appVersion,
          if (fcm != null && fcm.isNotEmpty) 'fcm_token': fcm,
        },
        options: Options(
          contentType: Headers.jsonContentType,
          sendTimeout: _timeout,
          receiveTimeout: _timeout,
        ),
      );
      final status = res.statusCode ?? 0;
      if (status < 200 || status >= 300) return false;
      await _state.setDeviceRegistration(signature);
      return true;
    } catch (e, st) {
      // Offline, timeout, server error, ...: nothing is stored, the next
      // start tries again. (The server links a phone to each business
      // separately now: no "device id is not available" refusal exists.)
      if (e is DioException && _isDeviceRevoked(e)) {
        final cb = onDeviceRevoked;
        if (cb != null) unawaited(cb().catchError((Object _) {}));
      }
      if (kDebugMode && e is DioException) {
        debugPrint('device registration refused: ${e.response?.data}');
      }
      developer.log(
        'device registration failed',
        name: 'SyncDeviceRegistrar',
        error: e,
        stackTrace: st,
      );
      return false;
    }
  }

  static bool _isDeviceRevoked(DioException e) {
    if (e.response?.statusCode != 401) return false;
    final data = e.response?.data;
    final error = data is Map ? data['error'] : null;
    final code = error is Map
        ? error['code']
        : (data is Map ? data['code'] : null);
    return code == 'device_revoked';
  }

  static Future<String?> _safe(Future<String?> Function() f) async {
    try {
      return await f();
    } catch (_) {
      return null;
    }
  }

  static String _clip(String s, int max) =>
      s.length <= max ? s : s.substring(0, max);
}
