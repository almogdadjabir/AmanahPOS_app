import 'package:uuid/uuid.dart';

/// The device id as the sync API takes it: it accepts UUIDs only, while an
/// Android install's stored id is the 16-hex `ANDROID_ID`.
///
/// Such an id is mapped to a name-based UUID, the same one every time, so the
/// server sees one stable device and nothing stored on the phone (the id, the
/// receipt number prefix, queued rows) has to change. An id that already is a
/// UUID (iOS) goes as it is.
String wireDeviceId(String id) {
  if (id.isEmpty || Uuid.isValidUUID(fromString: id)) return id;
  return const Uuid().v5(Namespace.url.value, 'amanapos:device:$id');
}
