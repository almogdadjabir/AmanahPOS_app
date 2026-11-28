import 'dart:io' show Platform;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Adds the contract headers (doc section 1) to EVERY request: language,
/// device id, app version, platform. One place; per-call code never sets
/// them.
class ApiHeadersInterceptor extends Interceptor {
  ApiHeadersInterceptor({
    required this.readLanguage,
    required this.readDeviceId,
    required this.readAppVersion,
    String? platform,
  }) : platform = platform ?? platformName();

  final Future<String?> Function() readLanguage;
  final Future<String?> Function() readDeviceId;
  final Future<String?> Function() readAppVersion;
  final String platform;

  /// Exactly `android` or `ios`. This app only ships on those; the C#
  /// desktop POS sends `desktop` from its own code.
  static String platformName() {
    if (!kIsWeb && Platform.isIOS) return 'ios';
    return 'android';
  }

  /// `ar` or `en`; anything else (or nothing) is sent as `en`, the app's
  /// default UI language, so the choice never depends on the server default.
  static String normalizeLanguage(String? raw) {
    final l = (raw ?? '').toLowerCase();
    return l.startsWith('ar') ? 'ar' : 'en';
  }

  /// The contract headers as a map, for clients that are not Dio
  /// interceptors (asset downloads to the BE host).
  /// Language of the last request, for synchronous offline rendering.
  static String lastLanguage = 'en';

  Future<Map<String, String>> headers() async {
    final device = await _safe(readDeviceId);
    final version = await _safe(readAppVersion);
    lastLanguage = normalizeLanguage(await _safe(readLanguage));
    return {
      'Accept-Language': lastLanguage,
      if (device != null && device.isNotEmpty) 'X-Device-ID': device,
      if (version != null && version.isNotEmpty) 'X-App-Version': version,
      'X-Platform': platform,
    };
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    options.headers.addAll(await headers());
    handler.next(options);
  }

  Future<String?> _safe(Future<String?> Function() f) async {
    try {
      return await f();
    } catch (_) {
      return null; // a header read must never fail the request
    }
  }
}
