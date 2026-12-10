import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/features/notification/data/models/notification_item.dart';
import 'package:amana_pos/features/notification/domain/notification_link.dart';
import 'package:flutter_test/flutter_test.dart';

/// The `data` maps below are what the server really sends
/// (apps/inventory/tasks.py, apps/notifications/tasks.py).
void main() {
  test('an expiry report opens the expiry list of its branch', () {
    final l = NotificationLink.fromData({
      'type': 'warning',
      'shop_id': 's1',
      'expiring_count': '3',
      'expired_count': '1',
    });
    expect(l!.route, RouteStrings.expiryAlertsScreen);
    expect(l.arguments, {'shop_id': 's1'});
  });

  test('a stock alert opens its product', () {
    final l = NotificationLink.fromData({
      'type': 'stock',
      'product_id': 'p1',
      'shop_id': 's1',
      'current_qty': '4',
      'min_qty': '10',
    });
    expect(l!.route, RouteStrings.productDetailScreen);
    expect(l.arguments, {'product_id': 'p1'});
  });

  test('other messages lead nowhere', () {
    expect(NotificationLink.fromData({}), isNull);
    expect(
      NotificationLink.fromData({
        'type': 'subscription',
        'business_id': 'b1',
        'days_remaining': '7',
      }),
      isNull,
    );
    expect(NotificationLink.fromData({'product_id': ''}), isNull);
  });

  test('the item reads the kind the server sends, and its data', () {
    final a = NotificationItem.fromJson({
      'id': '1',
      'notification_type': 'stock',
      'data': {'type': 'stock', 'product_id': 'p'},
    });
    expect(a.type, 'stock');
    expect(a.data['product_id'], 'p');
    expect(NotificationItem.fromJson({'id': '2'}).data, isEmpty);
    expect(NotificationItem.fromJson({'id': '2'}).type, 'info');
  });
}
