import 'dart:async';
import 'dart:developer' as developer;

import 'package:amana_pos/features/notification/data/models/device_registration.dart';

/// Who this install is, for login and `devices/register`.
class DeviceIdentity {
  const DeviceIdentity({
    required this.deviceId,
    required this.deviceName,
    required this.platform,
    required this.appVersion,
  });

  final String deviceId;
  final String deviceName;
  final String platform;
  final String appVersion;
}

/// Owns the push-device lifecycle: register, token rotation, unregister.
///
/// The server keeps one row per `(user, device_id)`, so the id always comes
/// from the single per-install source and a rotated FCM token is just
/// another register call with the same id.
class DeviceRegistrar {
  DeviceRegistrar({
    required this.identity,
    required this.fcmToken,
    required this.hasSession,
    required this.currentLanguage,
    required this.register,
    required this.unregisterToken,
    required this.readSignature,
    required this.writeSignature,
    this.onSessionReady,
    this.unregisterTimeout = const Duration(seconds: 2),
  });

  /// Runs on every register attempt that has a session (flush other pending
  /// account syncs, e.g. a language pick that failed offline).
  final Future<void> Function()? onSessionReady;

  /// `DeviceIdService.ensure()` + `DeviceInfoService` fields.
  final Future<DeviceIdentity> Function() identity;
  final Future<String?> Function() fcmToken;
  final Future<bool> Function() hasSession;
  final Future<String?> Function() currentLanguage;
  final Future<bool> Function(DeviceRegistration) register;
  final Future<bool> Function(String token) unregisterToken;
  final Future<String?> Function() readSignature;
  final Future<void> Function(String?) writeSignature;
  final Duration unregisterTimeout;

  Future<void>? _inFlight;
  bool _again = false;
  bool _againForce = false;

  /// Bumped by [unregister]; a register that started before it must not
  /// store a signature or count as done.
  int _generation = 0;

  /// Registers (or refreshes) this device. No-op when signed out, when there
  /// is no FCM token yet, or when nothing changed since the last success.
  ///
  /// [force] skips the "nothing changed" check: use it right after a login,
  /// because the signature knows the device, not which user is signed in.
  /// A call that arrives while one is running is not dropped: it runs once
  /// more after the current one (a token rotated mid-flight is registered).
  Future<void> registerIfSignedIn({bool force = false}) {
    if (_inFlight != null) {
      _again = true;
      _againForce = _againForce || force;
      return _inFlight!;
    }
    return _inFlight = _run(force).whenComplete(() => _inFlight = null);
  }

  Future<void> _run(bool force) async {
    await _register(force);
    while (_again) {
      final f = _againForce;
      _again = false;
      _againForce = false;
      await _register(f);
    }
  }

  Future<void> _register(bool force) async {
    final generation = _generation;
    try {
      if (!await hasSession()) return;
      try {
        await onSessionReady?.call();
      } catch (_) {}
      final token = await fcmToken();
      if (token == null || token.isEmpty) return;
      final id = await identity();
      final language = await currentLanguage();

      final signature = [
        id.deviceId,
        id.deviceName,
        token,
        id.appVersion,
        language ?? '',
      ].join('|');
      if (!force && await readSignature() == signature) return;

      // Signed out (or logging out) since we started: do not re-activate.
      if (generation != _generation || !await hasSession()) return;
      final ok = await register(
        DeviceRegistration(
          deviceId: id.deviceId,
          deviceName: id.deviceName,
          token: token,
          platform: id.platform,
          appVersion: id.appVersion,
          language: language,
        ),
      );
      // A failed call stores nothing, so the next trigger retries.
      if (ok && generation == _generation) await writeSignature(signature);
    } catch (e, st) {
      developer.log(
        'device register failed',
        name: 'DeviceRegistrar',
        error: e,
        stackTrace: st,
      );
    }
  }

  /// Logout (the server logout call already turned the push tokens off):
  /// forget the stored signature so the next sign-in registers again, and
  /// drop any register still in flight. Never throws.
  Future<void> forget() async {
    _generation++;
    try {
      await writeSignature(null);
    } catch (e) {
      developer.log('device forget failed: $e', name: 'DeviceRegistrar');
    }
  }

  /// Logout: deactivate this token. Best effort: never throws, waits at most
  /// [unregisterTimeout].
  Future<void> unregister() async {
    try {
      _generation++;
      final token = await fcmToken();
      await writeSignature(null);
      if (token == null || token.isEmpty) return;
      await unregisterToken(token).timeout(unregisterTimeout);
    } catch (e) {
      developer.log('device unregister failed: $e', name: 'DeviceRegistrar');
    }
  }
}
