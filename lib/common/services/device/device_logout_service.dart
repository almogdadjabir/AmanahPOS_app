import 'dart:async';
import 'dart:developer' as developer;

import 'package:dio/dio.dart';

/// Everything a sign-out does about THIS PHONE, in the order the backend
/// contract asks for (`POST api/v1/auth/logout/`):
///
///  1. tell the server (`refresh`, `device_id`, `fcm_token`): the refresh
///     token is blacklisted, the user's push tokens on the phone are turned
///     off and the phone leaves the business's device list. Short timeout,
///     best effort: a 401 means "already logged out", and NOTHING here ever
///     blocks the logout on the network;
///  2. delete the Firebase token: the only thing that stops notifications
///     when step 1 never reached the server (offline);
///  3. forget the device-registration signatures (push and sync) so the next
///     sign-in registers again;
///  4. cancel the OS background sync work: no worker runs with no session or
///     with the old account.
///
/// The device id is NOT touched: it belongs to the phone, whoever signs in.
/// Every step is isolated: a failure is logged and the next step still runs.
class DeviceLogoutService {
  DeviceLogoutService({
    required Dio dio,
    required Future<String> Function() deviceId,
    required Future<String?> Function() fcmToken,
    required Future<void> Function() deleteFcmToken,
    required Future<void> Function() forgetPushRegistration,
    required Future<void> Function() forgetSyncRegistration,
    required Future<void> Function() cancelBackgroundSync,
    Duration timeout = const Duration(seconds: 5),
  }) : _dio = dio,
       _deviceId = deviceId,
       _fcmToken = fcmToken,
       _deleteFcmToken = deleteFcmToken,
       _forgetPush = forgetPushRegistration,
       _forgetSync = forgetSyncRegistration,
       _cancelBackground = cancelBackgroundSync,
       _timeout = timeout;

  static const String path = 'api/v1/auth/logout/';

  final Dio _dio;
  final Future<String> Function() _deviceId;
  final Future<String?> Function() _fcmToken;
  final Future<void> Function() _deleteFcmToken;
  final Future<void> Function() _forgetPush;
  final Future<void> Function() _forgetSync;
  final Future<void> Function() _cancelBackground;
  final Duration _timeout;

  /// [refreshToken] must be read BEFORE the session is cleared. Never throws.
  Future<void> signOut({required String? refreshToken}) async {
    // Read first: step 2 clears the cached token.
    String? fcm;
    String? deviceId;
    try {
      fcm = await _fcmToken();
    } catch (_) {}
    try {
      deviceId = await _deviceId();
    } catch (_) {}

    await _step(
      'server logout',
      () => _serverLogout(refreshToken, deviceId, fcm),
    );
    await _step('delete push token', _deleteFcmToken);
    await _step('forget push registration', _forgetPush);
    await _step('forget sync registration', _forgetSync);
    await _step('cancel background sync', _cancelBackground);
  }

  Future<void> _serverLogout(
    String? refresh,
    String? deviceId,
    String? fcm,
  ) async {
    if (refresh == null || refresh.isEmpty) return; // nothing to blacklist
    final res = await _dio
        .post<dynamic>(
          path,
          data: {
            'refresh': refresh,
            if (deviceId != null && deviceId.isNotEmpty) 'device_id': deviceId,
            if (fcm != null && fcm.isNotEmpty) 'fcm_token': fcm,
          },
          options: Options(
            contentType: Headers.jsonContentType,
            // Every status is read here; 401 = already logged out.
            validateStatus: (_) => true,
            sendTimeout: _timeout,
            receiveTimeout: _timeout,
          ),
        )
        .timeout(_timeout);
    final status = res.statusCode ?? 0;
    if (status != 200 && status != 401) {
      developer.log('server logout answered $status', name: 'DeviceLogout');
    }
  }

  Future<void> _step(String what, Future<void> Function() run) async {
    try {
      await run();
    } catch (e, st) {
      developer.log(
        '$what failed',
        name: 'DeviceLogout',
        error: e,
        stackTrace: st,
      );
    }
  }
}
