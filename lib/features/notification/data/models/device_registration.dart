/// Body of `POST /api/v1/notifications/devices/register/`.
///
/// One row per `(user, deviceId)` server-side: a rotated FCM [token] with the
/// same [deviceId] swaps the token, it never adds a device.
class DeviceRegistration {
  const DeviceRegistration({
    required this.deviceId,
    required this.deviceName,
    required this.token,
    required this.platform,
    this.appVersion,
    this.language,
  });

  final String deviceId;
  final String deviceName;
  final String token;
  final String platform;
  final String? appVersion;
  final String? language;

  Map<String, dynamic> toJson() => {
    'device_id': deviceId,
    'device_name': deviceName,
    'token': token,
    'fcm_token': token,
    'platform': platform,
    if (appVersion != null && appVersion!.isNotEmpty) 'app_version': appVersion,
    if (language != null && language!.isNotEmpty) 'language': language,
  };
}
