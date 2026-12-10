import 'package:amana_pos/config/constants.dart';
import 'package:amana_pos/config/router/app_router.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/common/services/local/local_storage.dart';
import 'package:amana_pos/core/offline/data/offline_local_cache.dart';
import 'package:amana_pos/features/notification/data/models/notification_item.dart';
import 'package:amana_pos/features/notification/domain/notification_link.dart';
import 'package:amana_pos/features/notification/presentation/notification_detail_screen.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageRoute;
import 'package:flutter/widgets.dart';

typedef ProductLookup = Future<ProductData?> Function(String id);

/// Screens a notification must never be put on top of.
const _closedScreens = {
  RouteStrings.pinUnlockScreen,
  RouteStrings.pinSetupScreen,
  RouteStrings.login,
  RouteStrings.splash,
};

/// Opens what [link] points to. False when it cannot be opened, for example a
/// product that is not on this phone.
Future<bool> openNotificationLink(
  NavigatorState navigator,
  NotificationLink link, {
  ProductLookup? findProduct,
}) async {
  var arguments = link.arguments;
  if (link.route == RouteStrings.productDetailScreen) {
    ProductData? product;
    try {
      final find = findProduct ?? getIt<OfflineLocalCache>().getProduct;
      product = await find(arguments!['product_id'] as String);
    } catch (_) {}
    if (product == null) return false;
    arguments = {'product': product};
  }
  if (!navigator.mounted) return false;
  navigator.pushNamed(link.route, arguments: arguments);
  return true;
}

/// A tap on a phone alert while the app is running: shows the message, which
/// offers the way on.
Future<void> openPushNotification(
  Map<String, dynamic> data, {
  String? title,
  String? body,
  NavigatorState? navigator,
  Future<String?> Function()? readToken,
  Widget Function(NotificationItem item)? buildMessage,
}) async {
  final nav = navigator ?? Constants.navigatorKey.currentState;
  if (nav == null) return;
  final hasText =
      (title?.trim().isNotEmpty ?? false) || (body?.trim().isNotEmpty ?? false);
  if (!hasText && NotificationLink.fromData(data) == null) return;

  final token =
      await (readToken ??
          () => getIt<CacheStorage>().getValue(Constants.authToken))();
  if (token == null || token.isEmpty) return;

  // Checked after the waiting: the lock screen may have arrived meanwhile.
  if (_closedScreens.contains(AppRouter.currentRouteName)) return;
  if (!nav.mounted) return;

  if (!hasText) {
    nav.pushNamed(RouteStrings.notificationsScreen);
    return;
  }
  final item = NotificationItem(
    id: '',
    title: title,
    body: body,
    type: 'info',
    isRead: true,
    data: data,
  );
  nav.push(
    CupertinoPageRoute<void>(
      builder: (_) =>
          buildMessage?.call(item) ?? NotificationDetailScreen(item: item),
    ),
  );
}
