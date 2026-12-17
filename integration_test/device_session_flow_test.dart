// Phone-side sign-out and shared-device flow, against the REAL backend, on a
// real device/emulator:
//
//   flutter test integration_test/device_session_flow_test.dart -d <device-id> \
//     --dart-define=QA_AUTOMATION=true
//
// Accounts (test accounts, OTP 123456, PIN 1234): Sudani 912776979 and
// UAE 544097335 (a different business, on the SAME phone).
// What it proves, in order:
//   1  sign in: this phone registers for sync (no 403 "Device id is not
//      available"), under ONE device id
//   2  sign out: the server blacklists the refresh token, the sync / push
//      registration signatures are forgotten, the device id is unchanged
//   3  sign in as the other business on the same phone: it registers again
//      (200), same device id, and Firebase issued a NEW push token
import 'package:amana_pos/common/services/device/device_id_service.dart';
import 'package:amana_pos/common/services/local/local_storage.dart';
import 'package:amana_pos/config/constants.dart';
import 'package:amana_pos/config/environment/environment.dart';
import 'package:amana_pos/core/sync/sync_state_store.dart';
import 'package:amana_pos/core/sync/wire_device_id.dart';
import 'package:amana_pos/main.dart' as app;
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const _kSudani = '912776979';
const _kUae = '544097335';
const _kOtp = '123456';
const _kPin = '1234';

final _timings = <String, Duration>{};

String _screenTexts() {
  final out = <String>[];
  for (final e in find.byType(Text).evaluate()) {
    final w = e.widget as Text;
    final d = w.data ?? w.textSpan?.toPlainText();
    if (d != null && d.trim().isNotEmpty) out.add(d.trim());
  }
  return out.take(60).join(' | ');
}

/// Prompts that can appear on top of any screen (the push-permission ask
/// arrives 3 s after Home, the dollar-rate sheet after a sign-in).
Future<void> _dismissBlockers(WidgetTester t) async {
  for (final label in [RegExp('^Don.t allow\$'), RegExp('^Not now\$')]) {
    final f = find.textContaining(label).hitTestable();
    if (f.evaluate().isNotEmpty) {
      await t.tap(f.first, warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 400));
    }
  }
}

Future<void> _pumpUntil(
  WidgetTester t,
  Finder f, {
  Duration timeout = const Duration(seconds: 40),
  String? why,
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await t.pump(const Duration(milliseconds: 150));
    if (f.evaluate().isNotEmpty) return;
    await _dismissBlockers(t);
  }
  throw TestFailure(
    'Timed out waiting for ${why ?? f.describeMatch(Plurality.one)}. '
    'On screen: ${_screenTexts()}',
  );
}

Future<void> _tapText(WidgetTester t, String text, {bool last = false}) async {
  // Only widgets a finger could actually reach (tabs keep off-screen copies).
  final f = find.text(text).hitTestable();
  await _pumpUntil(t, f, timeout: const Duration(seconds: 20));
  await t.tap(last ? f.last : f.first, warnIfMissed: false);
  await t.pump(const Duration(milliseconds: 300));
}

/// Bottom-bar tab: its label is a Text; only the copy a finger can reach.
Future<void> _tapTab(WidgetTester t, String label) async {
  final f = find.text(label).hitTestable();
  await _pumpUntil(
    t,
    f,
    timeout: const Duration(seconds: 25),
    why: 'tab "$label"',
  );
  final at = t.getCenter(f.last);
  final g = await t.startGesture(at);
  await t.pump(const Duration(milliseconds: 120));
  await g.up();
  await t.pump(const Duration(milliseconds: 600));
}

Future<void> _enterPin(WidgetTester t) async {
  for (final d in _kPin.split('')) {
    await t.tap(find.text(d).first, warnIfMissed: false);
    await t.pump(const Duration(milliseconds: 250));
  }
}

Future<void> _signIn(
  WidgetTester t, {
  required String phone,
  required bool uae,
}) async {
  final who = uae ? 'UAE' : 'SDN';
  await _pumpUntil(t, find.text('Sign in'), why: 'sign-in screen');
  final lapA = Stopwatch()..start();
  if (uae) {
    for (
      var attempt = 0;
      attempt < 4 && find.text('+971').evaluate().isEmpty;
      attempt++
    ) {
      await _tapText(t, '+249');
      final flag = find.text('\u{1F1E6}\u{1F1EA}').hitTestable();
      await _pumpUntil(t, flag, why: 'UAE flag');
      await t.tap(flag.last, warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 900));
    }
    if (find.text('+971').evaluate().isEmpty) {
      throw TestFailure(
        'country did not switch to UAE. On screen: ${_screenTexts()}',
      );
    }
  }
  // After a sign-out the screen can be rebuilt once more (splash -> sign-in):
  // type until the field really holds the number.
  var typed = false;
  for (var attempt = 0; attempt < 6 && !typed; attempt++) {
    await t.pump(const Duration(seconds: 1));
    final field = find.byType(EditableText).hitTestable();
    if (field.evaluate().isEmpty) continue;
    await t.enterText(field.first, phone);
    await t.pump(const Duration(milliseconds: 500));
    typed = t
        .widget<EditableText>(find.byType(EditableText).hitTestable().first)
        .controller
        .text
        .replaceAll(' ', '')
        .contains(phone);
  }
  if (!typed) {
    throw TestFailure('phone not typed. On screen: ${_screenTexts()}');
  }
  await _tapText(t, 'Continue');
  await _pumpUntil(t, find.text('Enter code'), why: 'OTP screen');
  _timings['request OTP ($who) @${_timings.length}'] = lapA.elapsed;
  final lapB = Stopwatch()..start();
  await t.enterText(find.byType(EditableText).hitTestable().first, _kOtp);
  await _pumpUntil(
    t,
    find.text('Create a PIN code'),
    timeout: const Duration(seconds: 150),
    why: 'create-PIN screen',
  );
  _timings['verify OTP ($who) @${_timings.length}'] = lapB.elapsed;
  final lap = Stopwatch()..start();
  await _enterPin(t);
  await t.pump(const Duration(seconds: 1));
  await _enterPin(t); // confirm
  _timings['PIN done (${uae ? 'UAE' : 'SDN'}) @${_timings.length}'] =
      lap.elapsed;
}

/// Dismisses whatever the app shows on first entry (push-permission prompt,
/// the daily dollar-rate sheet) until Home's bottom bar is reachable.
Future<void> _reachHome(WidgetTester t) async {
  final end = DateTime.now().add(const Duration(seconds: 240));
  final setup = Stopwatch()..start();
  var sawSetup = false;
  while (DateTime.now().isBefore(end)) {
    await t.pump(const Duration(milliseconds: 300));
    await _dismissBlockers(t);
    if (find.text('Setting up your business').evaluate().isNotEmpty) {
      sawSetup = true; // first run on a device: one-time data download
      continue;
    }
    if (find.text('Net sales').evaluate().isNotEmpty) {
      if (sawSetup) _timings['first setup download'] = setup.elapsed;
      await t.pump(const Duration(seconds: 1));
      return;
    }
  }
  throw TestFailure('Home never became ready');
}

Future<void> _signOut(WidgetTester t) async {
  await _tapTab(t, 'More');
  final scroll = find.byType(Scrollable).first;
  await t.fling(scroll, const Offset(0, -2000), 3000);
  await t.pump(const Duration(milliseconds: 600));
  await _tapText(t, 'Sign out', last: false);
  await _pumpUntil(
    t,
    find.text('You will need your phone number to sign in again.'),
    why: 'sign-out confirmation',
  );
  await t.tap(find.text('Sign out').last);
  await _pumpUntil(
    t,
    find.text('Sign in'),
    timeout: const Duration(seconds: 60),
    why: 'sign-in screen after sign-out',
  );
}

/// Polls [read] until it returns a non-null value (or [timeout]).
Future<T?> _waitFor<T>(
  WidgetTester t,
  Future<T?> Function() read, {
  Duration timeout = const Duration(seconds: 60),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    final v = await read();
    if (v != null) return v;
    await t.pump(const Duration(milliseconds: 500));
    await _dismissBlockers(t);
  }
  return null;
}

/// Status of the refresh endpoint for [refresh] (blacklisted -> 401 / 400).
Future<int?> _refreshStatus(String refresh) async {
  final res =
      await Dio(
        BaseOptions(baseUrl: baseUrl, validateStatus: (_) => true),
      ).post<dynamic>(
        'api-public/v1/auth/token/refresh/',
        data: {'refresh': refresh},
      );
  return res.statusCode;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('sign-out is phone-side complete; another business can use the '
      'same phone', (t) async {
    final sem = t.ensureSemantics();
    app.main();
    await t.pump(const Duration(seconds: 3));

    // A phone that is still signed in from an earlier run starts clean.
    for (var i = 0; i < 40; i++) {
      await t.pump(const Duration(milliseconds: 500));
      if (find.text('Sign in').evaluate().isNotEmpty ||
          find.text('Enter your PIN').evaluate().isNotEmpty) {
        break;
      }
    }
    if (find.text('Enter your PIN').evaluate().isNotEmpty) {
      await _enterPin(t);
      await _reachHome(t);
      await _signOut(t);
    }

    final cache = getIt<CacheStorage>();

    // ── 1. first business: registers, one device id ─────────────────────
    await _signIn(t, phone: _kSudani, uae: false);
    await _reachHome(t);
    final deviceId = await getIt<DeviceIdService>().ensure();
    final wireId = wireDeviceId(deviceId);
    final regA = await _waitFor(
      t,
      () => getIt<SyncStateStore>().deviceRegistration(),
    );
    expect(
      regA,
      isNotNull,
      reason:
          'sync device registration never succeeded (a 403 would leave '
          'the signature empty)',
    );
    final pushSigA = await cache.getValue('device_registration_sig');
    final fcmA = await cache.getValue('fcm_token');
    final refreshA = await cache.getValue(Constants.refreshToken);
    expect(refreshA, isNotNull);
    expect(
      wireId,
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
        ),
      ),
      reason: 'the id sent everywhere is a lower-case UUID',
    );
    // ignore: avoid_print
    print(
      'device id (wire): $wireId  push registered: ${pushSigA != null}  '
      'fcm token: ${fcmA != null}',
    );

    // ── 2. sign out ─────────────────────────────────────────────────────
    final lap = Stopwatch()..start();
    await _signOut(t);
    _timings['sign-out'] = lap.elapsed;

    expect(
      await getIt<SyncStateStore>().deviceRegistration(),
      isNull,
      reason: 'sync registration signature kept after sign-out',
    );
    expect(
      await cache.getValue('device_registration_sig'),
      isNull,
      reason: 'push registration signature kept after sign-out',
    );
    expect(
      await getIt<DeviceIdService>().ensure(),
      deviceId,
      reason: 'the device id must survive sign-out',
    );
    final blacklisted = await _refreshStatus(refreshA!);
    expect(
      blacklisted,
      anyOf(400, 401),
      reason:
          'the server logout did not blacklist the refresh token '
          '(refresh answered $blacklisted)',
    );

    // ── 3. other business, same phone ───────────────────────────────────
    await _signIn(t, phone: _kUae, uae: true);
    await _reachHome(t);
    expect(await getIt<DeviceIdService>().ensure(), deviceId);
    final regB = await _waitFor(
      t,
      () => getIt<SyncStateStore>().deviceRegistration(),
    );
    expect(
      regB,
      isNotNull,
      reason:
          'the second business could not register the same phone '
          '(this was the 403)',
    );
    final fcmB = await cache.getValue('fcm_token');
    if (fcmA != null && fcmB != null) {
      expect(fcmB, isNot(fcmA), reason: 'Firebase kept the old push token');
    }

    // ignore: avoid_print
    print('=== DEVICE FLOW TIMINGS ===');
    _timings.forEach(
      (k, v) => print('$k: ${v.inMilliseconds} ms'),
    ); // ignore: avoid_print
    await _signOut(t);
    sem.dispose();
  }, timeout: const Timeout(Duration(minutes: 15)));
}
