class OtpVerifyRequest {
  String? phone;
  String? otp;
  String? fcmToken;
  String? platform;
  String? deviceId;
  String? deviceName;
  String? appVersion;

  OtpVerifyRequest({
    this.phone,
    this.otp,
    this.fcmToken,
    this.platform,
    this.deviceId,
    this.deviceName,
    this.appVersion,
  });

  OtpVerifyRequest.fromJson(Map<String, dynamic> json) {
    phone = json['phone'];
    otp = json['otp'];
    fcmToken = json['fcm_token'];
    platform = json['platform'];
    deviceId = json['device_id'];
    deviceName = json['device_name'];
    appVersion = json['app_version'];
  }
  Map<String, dynamic> toJson() => {
    'phone': phone,
    'otp': otp,
    if (fcmToken != null) 'fcm_token': fcmToken,
    if (platform != null) 'platform': platform,
    if (deviceId != null) 'device_id': deviceId,
    if (deviceName != null) 'device_name': deviceName,
    if (appVersion != null) 'app_version': appVersion,
  };
}
