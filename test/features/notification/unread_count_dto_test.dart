import 'package:amana_pos/features/notification/data/models/notifications_unread_vount_response_dto.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  int? parse(Map<String, dynamic> j) =>
      NotificationsUnreadCountResponseDto.fromJson(j).unreadCount;

  test('reads the count whichever key the server uses', () {
    expect(parse({'unread_count': 3}), 3);
    expect(parse({'count': 7}), 7); // as docs/notifications.md documents it
    expect(
      parse({
        'data': {'unread_count': 2},
      }),
      2,
    );
    expect(parse({'count': '5'}), 5);
    expect(parse({}), isNull);
  });
}
