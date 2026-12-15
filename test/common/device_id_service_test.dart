import 'package:amana_pos/common/services/device/device_id_service.dart';
import 'package:amana_pos/common/services/local/local_storage.dart';
import 'package:amana_pos/config/constants.dart';
import 'package:amana_pos/core/sync/wire_device_id.dart';
import 'package:uuid/uuid.dart';
import 'package:amana_pos/core/network/contract/api_headers_interceptor.dart';
import 'package:flutter_test/flutter_test.dart';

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
  late _Storage storage;
  setUp(() {
    storage = _Storage();
    Constants.tempDeviceId = '';
  });

  test('generated once from native, cached, reused (Baraka flow)', () async {
    var calls = 0;
    DeviceIdService make() => DeviceIdService(
      storage: storage,
      native: () async => 'native-${++calls}',
    );
    expect(await make().ensure(), 'native-1');
    expect(storage.values[Constants.deviceId], 'native-1');
    expect(Constants.tempDeviceId, 'native-1');
    expect(await make().ensure(), 'native-1'); // restart: from cache
    expect(calls, 1);
  });

  test('an existing id elsewhere (seed) is adopted over native', () async {
    final s = DeviceIdService(
      storage: storage,
      seed: () async => 'old-sync-uuid',
      native: () async => 'native',
    );
    expect(await s.ensure(), 'old-sync-uuid');
  });

  test('native empty or throwing still yields a stable id', () async {
    final s = DeviceIdService(storage: storage, native: () async => '');
    final id = await s.ensure();
    expect(id, isNotEmpty);
    expect(
      await DeviceIdService(
        storage: storage,
        native: () async => '',
      ).forHeader(),
      id,
    );
  });

  test('forHeader: cache, then temp id, then generates', () async {
    final s = DeviceIdService(storage: storage, native: () async => 'n');
    Constants.tempDeviceId = 'temp';
    expect(await s.forHeader(), wireDeviceId('temp'));
    storage.values[Constants.deviceId] = 'cached';
    expect(await s.forHeader(), wireDeviceId('cached'));
    storage.values.clear();
    Constants.tempDeviceId = '';
    expect(await s.forHeader(), wireDeviceId('n'));
  });

  test(
    'forHeader is always a lower-case UUID (iOS upper-case, Android hex)',
    () async {
      final s = DeviceIdService(storage: storage, native: () async => 'n');
      storage.values[Constants.deviceId] =
          '6F9619FF-8B86-4011-B42D-00C04FC964FF';
      expect(await s.forHeader(), '6f9619ff-8b86-4011-b42d-00c04fc964ff');
      storage.values[Constants.deviceId] = '9774d56d682e549c';
      final h = await s.forHeader();
      expect(Uuid.isValidUUID(fromString: h), isTrue);
      expect(h, h.toLowerCase());
      expect(await s.forHeader(), h); // stable
    },
  );

  test('platform is android or ios only, never desktop', () {
    expect(ApiHeadersInterceptor.platformName(), anyOf('android', 'ios'));
  });

  test('headers() map always carries Accept-Language and platform', () async {
    final h = await ApiHeadersInterceptor(
      readLanguage: () async => 'ar',
      readDeviceId: () async => 'd',
      readAppVersion: () async => '1.0.0',
      platform: 'ios',
    ).headers();
    expect(h, {
      'Accept-Language': 'ar',
      'X-Device-ID': 'd',
      'X-App-Version': '1.0.0',
      'X-Platform': 'ios',
    });
  });
}
