import 'dart:async';

import 'package:amana_pos/common/services/notifications/device_registrar.dart';
import 'package:amana_pos/features/notification/data/models/device_registration.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late bool signedIn;
  late String? token;
  late String? sig;
  late bool registerOk;
  late bool registerThrows;
  late List<DeviceRegistration> sent;
  late List<String> unregistered;
  late Future<bool> Function(String) unregisterImpl;

  DeviceRegistrar build() => DeviceRegistrar(
    identity: () async => const DeviceIdentity(
      deviceId: 'dev-1',
      deviceName: 'iPhone 16 Pro',
      platform: 'ios',
      appVersion: '1.0.0',
    ),
    fcmToken: () async => token,
    hasSession: () async => signedIn,
    currentLanguage: () async => 'ar',
    register: (r) async {
      sent.add(r);
      if (registerThrows) throw StateError('boom');
      return registerOk;
    },
    unregisterToken: (t) => unregisterImpl(t),
    readSignature: () async => sig,
    writeSignature: (s) async => sig = s,
    unregisterTimeout: const Duration(milliseconds: 50),
  );

  setUp(() {
    signedIn = true;
    token = 'token-aaaaaaaaaaaaaaaaaaaa';
    sig = null;
    registerOk = true;
    registerThrows = false;
    sent = [];
    unregistered = [];
    unregisterImpl = (t) async {
      unregistered.add(t);
      return true;
    };
  });

  test('signed out: no call', () async {
    signedIn = false;
    await build().registerIfSignedIn();
    expect(sent, isEmpty);
  });

  test('no fcm token yet: no call, no crash', () async {
    token = null;
    await build().registerIfSignedIn();
    expect(sent, isEmpty);
  });

  test('same state twice registers once', () async {
    final r = build();
    await r.registerIfSignedIn();
    await r.registerIfSignedIn();
    expect(sent, hasLength(1));
    expect(sent.single.deviceId, 'dev-1');
    expect(sent.single.language, 'ar');
  });

  test('rotated token keeps the same device_id', () async {
    final r = build();
    await r.registerIfSignedIn();
    token = 'token-bbbbbbbbbbbbbbbbbbbb';
    await r.registerIfSignedIn();
    expect(sent, hasLength(2));
    expect(sent[0].deviceId, sent[1].deviceId);
    expect(sent[1].token, 'token-bbbbbbbbbbbbbbbbbbbb');
  });

  test('failed register is retried next time', () async {
    registerOk = false;
    final r = build();
    await r.registerIfSignedIn();
    registerOk = true;
    await r.registerIfSignedIn();
    expect(sent, hasLength(2));
    expect(sig, isNotNull);
  });

  test('thrown register is swallowed', () async {
    registerThrows = true;
    await build().registerIfSignedIn();
    expect(sig, isNull);
  });

  test('unregister sends the token and clears the signature', () async {
    final r = build();
    await r.registerIfSignedIn();
    await r.unregister();
    expect(unregistered, ['token-aaaaaaaaaaaaaaaaaaaa']);
    expect(sig, isNull);
  });

  test('unregister that hangs or throws never blocks logout', () async {
    unregisterImpl = (_) => Completer<bool>().future;
    await build().unregister();
    unregisterImpl = (_) async => throw StateError('offline');
    await build().unregister();
  });

  test(
    'force re-registers even when nothing changed (new user login)',
    () async {
      final r = build();
      await r.registerIfSignedIn();
      await r.registerIfSignedIn(force: true);
      expect(sent, hasLength(2));
    },
  );

  test('token rotated while a register is running is not lost', () async {
    final gate = Completer<void>();
    var first = true;
    final r = DeviceRegistrar(
      identity: () async => const DeviceIdentity(
        deviceId: 'dev-1',
        deviceName: 'n',
        platform: 'ios',
        appVersion: '1',
      ),
      fcmToken: () async => token,
      hasSession: () async => true,
      currentLanguage: () async => 'en',
      register: (r) async {
        sent.add(r);
        if (first) {
          first = false;
          await gate.future;
        }
        return true;
      },
      unregisterToken: (_) async => true,
      readSignature: () async => sig,
      writeSignature: (s) async => sig = s,
    );
    final a = r.registerIfSignedIn();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    token = 'token-bbbbbbbbbbbbbbbbbbbb';
    final b = r.registerIfSignedIn();
    gate.complete();
    await Future.wait([a, b]);
    expect(sent.map((e) => e.token), [
      'token-aaaaaaaaaaaaaaaaaaaa',
      'token-bbbbbbbbbbbbbbbbbbbb',
    ]);
  });

  test(
    'a register in flight during logout does not store a signature',
    () async {
      final gate = Completer<void>();
      final r = DeviceRegistrar(
        identity: () async => const DeviceIdentity(
          deviceId: 'dev-1',
          deviceName: 'n',
          platform: 'ios',
          appVersion: '1',
        ),
        fcmToken: () async => token,
        hasSession: () async => true,
        currentLanguage: () async => 'en',
        register: (_) async {
          await gate.future;
          return true;
        },
        unregisterToken: (_) async => true,
        readSignature: () async => sig,
        writeSignature: (s) async => sig = s,
      );
      final reg = r.registerIfSignedIn();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await r.unregister();
      gate.complete();
      await reg;
      expect(sig, isNull);
    },
  );
}
