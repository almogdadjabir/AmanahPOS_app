import 'package:amana_pos/common/services/device/device_info_service.dart';
import 'package:amana_pos/common/services/local/local_storage.dart';
import 'package:amana_pos/config/constants.dart';
import 'package:amana_pos/core/sync/wire_device_id.dart';
import 'package:uuid/uuid.dart';

/// Per-install device id, same flow as Baraka's startup bloc: read the cached
/// id (`Constants.deviceId`); if there is none, ask the native layer
/// (`getDeviceId`, the same Build serial / ANDROID_ID / iOS DeviceUUID code
/// as Baraka), save it, and keep it in [Constants.tempDeviceId] so a request
/// sent before the cache is readable still carries it.
///
/// [seed] lets an install that already has an id elsewhere (the sync store's
/// `device_id`, registered with the server) keep that id instead of getting
/// a second identity.
class DeviceIdService {
  DeviceIdService({
    required CacheStorage storage,
    Future<String?> Function()? seed,
    Future<String> Function()? native,
    Uuid? uuid,
  }) : _storage = storage,
       _seed = seed,
       _native = native ?? DeviceInfoService.instance.getDeviceId,
       _uuid = uuid ?? const Uuid();

  final CacheStorage _storage;
  final Future<String?> Function()? _seed;
  final Future<String> Function() _native;
  final Uuid _uuid;
  Future<String>? _inFlight;

  /// The id; generated and saved on first call. Never empty, never throws.
  Future<String> ensure() => _inFlight ??= _ensure();

  Future<String> _ensure() async {
    try {
      final cached = await _storage.getValue(Constants.deviceId);
      if (cached != null && cached.isNotEmpty) {
        Constants.tempDeviceId = cached;
        return cached;
      }
      var id = (await _seed?.call()) ?? '';
      if (id.isEmpty) id = await _native();
      if (id.isEmpty) id = _uuid.v4(); // native unavailable: still stable
      Constants.tempDeviceId = id;
      await _storage.save(Constants.deviceId, id);
      return id;
    } catch (_) {
      if (Constants.tempDeviceId.isEmpty) Constants.tempDeviceId = _uuid.v4();
      return Constants.tempDeviceId;
    } finally {
      _inFlight = null;
    }
  }

  /// Header value: cached id, else the temp id, else generate (Baraka sends
  /// `deviceId ?? tempDeviceId`).
  ///
  /// Always the wire form (lower-case UUID, see [wireDeviceId]): the same id
  /// login, push registration and sync send, so every request names one
  /// device. The raw native id (iOS upper-case UUID, Android 16-hex
  /// ANDROID_ID) stays what is stored.
  Future<String> forHeader() async => wireDeviceId(await _rawForHeader());

  Future<String> _rawForHeader() async {
    final cached = await _storage.getValue(Constants.deviceId);
    if (cached != null && cached.isNotEmpty) return cached;
    if (Constants.tempDeviceId.isNotEmpty) return Constants.tempDeviceId;
    return ensure();
  }
}
