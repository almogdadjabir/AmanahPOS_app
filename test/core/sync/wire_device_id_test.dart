import 'package:amana_pos/core/sync/contract/sync_contract.dart';
import 'package:amana_pos/core/sync/outbox/outbox_entry.dart';
import 'package:amana_pos/core/sync/wire_device_id.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

void main() {
  const androidId = '90a715300087245a';

  test('an Android id becomes the same UUID every time', () {
    final wire = wireDeviceId(androidId);

    expect(Uuid.isValidUUID(fromString: wire), isTrue);
    expect(wireDeviceId(androidId), wire);
    expect(wireDeviceId('90a715300087245b'), isNot(wire));
  });

  test('an id that is already a UUID is sent in lower case', () {
    const iosId = '3F2504E0-4F89-11D3-9A0C-0305E82C3301';
    expect(wireDeviceId(iosId), iosId.toLowerCase());
    expect(wireDeviceId(iosId.toLowerCase()), iosId.toLowerCase());
  });

  test('a push sends a UUID, also for rows queued with the stored id', () {
    final json = buildPushRequestJson(
      deviceId: androidId,
      appVersion: '1.0.0',
      clientTime: DateTime.utc(2026),
      mutations: [
        OutboxEntry.fromRow({
          'seq': 1,
          'mutation_id': 'm1',
          'entity': 'sale',
          'op': 'create',
          'entity_id': 's1',
          'occurred_at': '2026-01-01T00:00:00.000Z',
          'payload_json': '{"device_id":"$androidId"}',
          'status': 'pending',
          'attempts': 0,
          'created_at': '2026-01-01T00:00:00.000Z',
          'scope': 'u|t',
        }),
      ],
    );
    final sent = (json['mutations'] as List).single as Map;

    expect(json['device_id'], wireDeviceId(androidId));
    expect((sent['payload'] as Map)['device_id'], wireDeviceId(androidId));
  });
}
