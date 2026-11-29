import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/features/notification/data/models/notification_item.dart';
import 'package:amana_pos/features/notification/domain/notification_link.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('expiry_digest opens expiry alerts for the shop', () {
    final l = NotificationLink.fromData({
      'type': 'expiry_digest',
      'shop_id': 's1',
      'expiring_count': 3,
      'expired_count': 1,
    });
    expect(l!.route, RouteStrings.expiryAlertsScreen);
    expect(l.arguments, {'shop_id': 's1'});
  });

  test('low_stock opens products with ids', () {
    final l = NotificationLink.fromData({
      'type': 'low_stock',
      'shop_id': 's1',
      'product_id': 'p1',
    });
    expect(l!.route, RouteStrings.productScreen);
    expect(l.arguments, {'shop_id': 's1', 'product_id': 'p1'});
  });

  test('unknown or missing type has no link and never throws', () {
    expect(NotificationLink.fromData({}), isNull);
    expect(NotificationLink.fromData({'type': 'sale'}), isNull);
    expect(NotificationLink.fromData({'type': 'expiry_digest'})!.arguments, {});
  });

  test('item parses data map; absent data is empty', () {
    final a = NotificationItem.fromJson({
      'id': '1',
      'type': 'info',
      'data': {'type': 'low_stock', 'product_id': 'p'},
    });
    expect(a.data['product_id'], 'p');
    expect(NotificationItem.fromJson({'id': '2'}).data, isEmpty);
  });
}
