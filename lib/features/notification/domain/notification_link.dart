import 'package:amana_pos/config/router/route_strings.dart';

/// Where a notification leads, from its language-independent `data`
/// (`type`, `shop_id`, `product_id`). Never from title/body text.
class NotificationLink {
  const NotificationLink(this.route, [this.arguments]);

  final String route;
  final Map<String, dynamic>? arguments;

  static NotificationLink? fromData(Map<String, dynamic> data, {String? type}) {
    final t = (data['type'] ?? type)?.toString();
    switch (t) {
      case 'expiry_digest':
        return NotificationLink(RouteStrings.expiryAlertsScreen, {
          if (data['shop_id'] != null) 'shop_id': data['shop_id'].toString(),
        });
      case 'low_stock':
        return NotificationLink(RouteStrings.productScreen, {
          if (data['shop_id'] != null) 'shop_id': data['shop_id'].toString(),
          if (data['product_id'] != null)
            'product_id': data['product_id'].toString(),
        });
      default:
        return null;
    }
  }
}
