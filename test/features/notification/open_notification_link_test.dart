import 'package:amana_pos/config/router/app_router.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/core/offline/data/offline_local_cache.dart';
import 'package:amana_pos/features/notification/data/models/notification_item.dart';
import 'package:amana_pos/features/notification/domain/notification_link.dart';
import 'package:amana_pos/features/notification/presentation/open_notification_link.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/sync/support/test_db.dart';

const _stock = {'type': 'stock', 'product_id': 'p1', 'shop_id': 's1'};
const _expiry = {'type': 'warning', 'shop_id': 's1', 'expiring_count': '2'};

void main() {
  final pushed = <RouteSettings>[];
  final opened = <NotificationItem>[];
  final navKey = GlobalKey<NavigatorState>();

  Future<ProductData?> found(String id) async => ProductData(id: id);

  setUp(() {
    pushed.clear();
    opened.clear();
    AppRouter.currentRouteName = RouteStrings.mainScreen;
  });

  Future<void> pumpApp(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      navigatorKey: navKey,
      home: const SizedBox(),
      onGenerateRoute: (s) {
        pushed.add(s);
        return MaterialPageRoute<void>(
          settings: s,
          builder: (_) => const SizedBox(),
        );
      },
    ),
  );

  Future<void> tap(
    WidgetTester tester,
    Map<String, dynamic> data, {
    String? title = 'Low Stock Alert',
    String? token = 't',
  }) async {
    await openPushNotification(
      data,
      title: title,
      body: title == null ? null : 'Milk is running low.',
      navigator: navKey.currentState,
      readToken: () async => token,
      buildMessage: (item) {
        opened.add(item);
        return const SizedBox();
      },
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a tapped phone alert opens its message', (tester) async {
    await pumpApp(tester);
    await tap(tester, _stock);
    expect(opened.single.title, 'Low Stock Alert');
    expect(opened.single.body, 'Milk is running low.');
    expect(opened.single.data['product_id'], 'p1');
    expect(pushed, isEmpty);
  });

  testWidgets('without its text it opens the list of messages', (tester) async {
    await pumpApp(tester);
    await tap(tester, _stock, title: null);
    expect(pushed.single.name, RouteStrings.notificationsScreen);
  });

  testWidgets('nothing opens when signed out', (tester) async {
    await pumpApp(tester);
    await tap(tester, _expiry, token: null);
    expect(opened, isEmpty);
    expect(pushed, isEmpty);
  });

  for (final screen in [
    RouteStrings.pinUnlockScreen,
    RouteStrings.pinSetupScreen,
    RouteStrings.login,
    RouteStrings.splash,
  ]) {
    testWidgets('nothing is put on top of $screen', (tester) async {
      await pumpApp(tester);
      AppRouter.currentRouteName = screen;
      await tap(tester, _stock);
      expect(opened, isEmpty);
      expect(pushed, isEmpty);
    });
  }

  testWidgets('a link opens the product it names', (tester) async {
    await pumpApp(tester);
    final ok = await openNotificationLink(
      navKey.currentState!,
      NotificationLink.fromData(_stock)!,
      findProduct: found,
    );
    expect(ok, isTrue);
    final args = pushed.single.arguments! as Map<String, dynamic>;
    expect((args['product'] as ProductData).id, 'p1');
  });

  test('one product is read by id from the local database', () async {
    final odb = await openTestDb();
    final db = await odb.database;
    addTearDown(db.close);
    await db.insert('products', {
      'id': 'p1',
      'name': 'Milk',
      'json': '{"id":"p1","name":"Milk"}',
    });
    final cache = OfflineLocalCache(odb);
    expect((await cache.getProduct('p1'))?.name, 'Milk');
    expect(await cache.getProduct('nope'), isNull);
  });
}
