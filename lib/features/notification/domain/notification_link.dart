import 'package:amana_pos/config/router/route_strings.dart';

/// Where a notification leads, from its language-independent `data`. Never
/// from title or body text, and not from `data.type`: the server sends
/// "stock" and "warning" there, so the ids and counts decide.
class NotificationLink {
  const NotificationLink(this.route, [this.arguments]);

  final String route;
  final Map<String, dynamic>? arguments;

  static NotificationLink? fromData(Map<String, dynamic> data) {
    // Expiry report: counts for one branch.
    if (data['expiring_count'] != null || data['expired_count'] != null) {
      return NotificationLink(RouteStrings.expiryAlertsScreen, {
        if (data['shop_id'] != null) 'shop_id': data['shop_id'].toString(),
      });
    }
    // Stock alert: one product.
    final productId = data['product_id']?.toString() ?? '';
    if (productId.isEmpty) return null;
    return NotificationLink(RouteStrings.productDetailScreen, {
      'product_id': productId,
    });
  }
}
