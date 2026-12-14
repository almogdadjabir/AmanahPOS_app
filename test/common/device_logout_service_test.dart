import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:amana_pos/common/services/device/device_id_service.dart';
import 'package:amana_pos/common/services/device/device_logout_service.dart';
import 'package:amana_pos/common/services/local/local_storage.dart';
import 'package:amana_pos/config/constants.dart';
import 'package:amana_pos/core/sync/wire_device_id.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final bodies = <Map<String, dynamic>>[];
  Future<ResponseBody> Function() reply = () async =>
      ResponseBody.fromString('{"success":true}', 200, headers: _json);

  static const _json = {
    Headers.contentTypeHeader: ['application/json'],
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final bytes = <int>[];
    if (requestStream != null) {
      await for (final c in requestStream) {
        bytes.addAll(c);
      }
    }
    requests.add(options);
    bodies.add(jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>);
    return reply();
  }

  @override
  void close({bool force = false}) {}
}

class _Storage implements CacheStorage {
  final values = <String, String?>{};
  @override
  Future<String?> getValue(String key) async => values[key];
  @override
  Future<bool> save(String key, String? value) async {
    values[key] = value;
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  late _Adapter adapter;
  late List<String> steps;
  late Object? deleteError;

  setUp(() {
    adapter = _Adapter();
    steps = [];
    deleteError = null;
  });

  DeviceLogoutService make({Duration timeout = const Duration(seconds: 5)}) {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test/'))
      ..httpClientAdapter = adapter;
    return DeviceLogoutService(
      dio: dio,
      deviceId: () async => 'dd669c2f-08f9-54e5-bf56-4b170d2a4c99',
      fcmToken: () async => 'fcm-token-1',
      deleteFcmToken: () async {
        steps.add('deleteToken');
        if (deleteError != null) throw deleteError!;
      },
      forgetPushRegistration: () async => steps.add('forgetPush'),
      forgetSyncRegistration: () async => steps.add('forgetSync'),
      cancelBackgroundSync: () async => steps.add('cancelBackground'),
      timeout: timeout,
    );
  }

  const all = ['deleteToken', 'forgetPush', 'forgetSync', 'cancelBackground'];

  test(
    'sends refresh, device_id and fcm_token, then every local step',
    () async {
      await make().signOut(refreshToken: 'refresh-1');

      final req = adapter.requests.single;
      expect(req.uri.toString(), 'https://api.test/api/v1/auth/logout/');
      expect(req.method, 'POST');
      // No access token: it works with an expired one.
      expect(req.headers.containsKey('Authorization'), isFalse);
      expect(adapter.bodies.single, {
        'refresh': 'refresh-1',
        'device_id': 'dd669c2f-08f9-54e5-bf56-4b170d2a4c99',
        'fcm_token': 'fcm-token-1',
      });
      expect(steps, all);
    },
  );

  test('a 401 (already logged out) is success: the rest still runs', () async {
    adapter.reply = () async => ResponseBody.fromString(
      '{"success":false}',
      401,
      headers: _Adapter._json,
    );
    await make().signOut(refreshToken: 'dead');
    expect(steps, all);
  });

  test('a 500 or a network error never stops the logout', () async {
    adapter.reply = () async =>
        ResponseBody.fromString('{}', 500, headers: _Adapter._json);
    await make().signOut(refreshToken: 'r');
    expect(steps, all);

    steps.clear();
    adapter.reply = () async => throw DioException.connectionError(
      requestOptions: RequestOptions(),
      reason: 'offline',
    );
    await make().signOut(refreshToken: 'r');
    expect(steps, all);
  });

  test(
    'a slow server is cut at the timeout, then the local steps run',
    () async {
      adapter.reply = () => Completer<ResponseBody>().future; // never answers
      final watch = Stopwatch()..start();
      await make(
        timeout: const Duration(milliseconds: 80),
      ).signOut(refreshToken: 'r');
      expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
      expect(steps, all);
    },
  );

  test(
    'deleteToken throwing is logged; the following steps still run',
    () async {
      deleteError = StateError('firebase down');
      await make().signOut(refreshToken: 'r');
      expect(steps, all);
    },
  );

  test(
    'no refresh token: nothing is sent, the local steps still run',
    () async {
      await make().signOut(refreshToken: null);
      expect(adapter.requests, isEmpty);
      expect(steps, all);
    },
  );

  test(
    'the device id is the same for two accounts and survives logout',
    () async {
      final storage = _Storage();
      Constants.tempDeviceId = '';
      final ids = DeviceIdService(
        storage: storage,
        native: () async => '90a715300087245a',
      );

      final accountA = wireDeviceId(await ids.ensure());
      await make().signOut(refreshToken: 'a'); // A signs out
      final accountB = wireDeviceId(
        await DeviceIdService(
          storage: storage,
          native: () async => 'other',
        ).ensure(),
      );

      expect(accountB, accountA);
      expect(storage.values[Constants.deviceId], '90a715300087245a');
    },
  );
}
