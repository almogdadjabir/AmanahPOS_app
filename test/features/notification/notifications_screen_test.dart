import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/services/local/local_storage.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/core/offline/data/offline_local_cache.dart';
import 'package:amana_pos/features/notification/data/models/notification_item.dart';
import 'package:amana_pos/features/notification/data/models/notifications_unread_vount_response_dto.dart';
import 'package:amana_pos/features/notification/domain/usecase/notification_usecases.dart';
import 'package:amana_pos/features/notification/presentation/bloc/notification_bloc.dart';
import 'package:amana_pos/features/notification/presentation/notification_detail_screen.dart';
import 'package:amana_pos/features/notification/presentation/notifications_screen.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/business_clock_registration.dart';

class _MockUseCases extends Mock implements NotificationUseCases {}

class _MockCache extends Mock implements CacheStorage {}

class _MockLocal extends Mock implements OfflineLocalCache {}

NotificationItem _n(
  String id, {
  bool read = false,
  Map<String, dynamic> data = const {},
}) => NotificationItem(
  id: id,
  title: 'Title $id',
  body: 'Body $id',
  type: 'info',
  isRead: read,
  createdAt: DateTime.now(),
  data: data,
);

void main() {
  useBusinessClock();

  late _MockUseCases useCases;
  late _MockLocal local;
  late List<RouteSettings> pushed;

  setUp(() {
    useCases = _MockUseCases();
    local = _MockLocal();
    pushed = [];
    getIt.registerSingleton<OfflineLocalCache>(local);
    when(() => useCases.getUnreadCount()).thenAnswer(
      (_) async => Right(NotificationsUnreadCountResponseDto(unreadCount: 2)),
    );
    when(() => useCases.markRead(any())).thenAnswer((_) async => Right(true));
  });
  tearDown(() => getIt.unregister<OfflineLocalCache>());

  Future<void> pump(WidgetTester tester, List<NotificationItem> items) async {
    when(() => useCases.getNotifications(cursor: true)).thenAnswer(
      (_) async =>
          Right(NotificationListResponse(count: items.length, results: items)),
    );
    final cache = _MockCache();
    when(() => cache.save(any(), any())).thenAnswer((_) async => true);
    when(() => cache.getValue(any())).thenAnswer((_) async => null);
    final bloc = NotificationBloc(useCases: useCases, cacheStorage: cache);
    addTearDown(bloc.close);

    await tester.pumpWidget(
      BlocProvider<NotificationBloc>.value(
        value: bloc,
        child: MaterialApp(
          theme: AppTheme.withDs(
            AppTheme.light,
            isDark: false,
            isBigFont: false,
          ),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: const NotificationsScreen(),
          onGenerateRoute: (s) {
            pushed.add(s);
            return MaterialPageRoute<void>(
              settings: s,
              builder: (_) => const SizedBox(),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder dot(String id) => find.byKey(ValueKey('nf-dot-$id'));

  testWidgets('text rows: a dot on unread only, no icons, no switch', (
    tester,
  ) async {
    await pump(tester, [_n('a'), _n('b'), _n('c', read: true)]);
    expect(find.text('2 unread'), findsOneWidget);
    expect(find.text('Body a'), findsOneWidget);
    expect(dot('a'), findsOneWidget);
    expect(dot('b'), findsOneWidget);
    expect(dot('c'), findsNothing);
    expect(find.byType(DsBeautifulIcon), findsNothing);
    expect(find.byType(DsSegmentedControl), findsNothing);
  });

  testWidgets('mark all read clears the dots and the button', (tester) async {
    when(() => useCases.markAllRead()).thenAnswer((_) async => Right(true));
    await pump(tester, [_n('a'), _n('b')]);
    await tester.tap(find.text('Mark all read'));
    await tester.pumpAndSettle();
    expect(dot('a'), findsNothing);
    expect(find.text('All read'), findsOneWidget);
    expect(find.text('Mark all read'), findsNothing);
  });

  Finder page() => find.byType(NotificationDetailScreen);
  Finder action(String label) => find.widgetWithText(DsButton, label);

  testWidgets('a stock alert opens the message, with a way to the product', (
    tester,
  ) async {
    when(
      () => local.getProduct('p1'),
    ).thenAnswer((_) async => ProductData(id: 'p1'));
    await pump(tester, [
      _n('a', data: {'type': 'stock', 'product_id': 'p1'}),
    ]);
    await tester.tap(find.text('Title a'));
    await tester.pumpAndSettle();
    expect(page(), findsOneWidget);
    expect(find.text('Body a'), findsWidgets);
    expect(pushed, isEmpty, reason: 'nothing opens until they ask');
    verify(() => useCases.markRead('a')).called(1);

    await tester.tap(action('Open product'));
    await tester.pumpAndSettle();
    expect(pushed.single.name, RouteStrings.productDetailScreen);
  });

  testWidgets('an expiry alert offers the expiry list', (tester) async {
    await pump(tester, [
      _n('a', data: {'shop_id': 's1', 'expiring_count': '2'}),
    ]);
    await tester.tap(find.text('Title a'));
    await tester.pumpAndSettle();
    await tester.tap(action('Review expiring items'));
    await tester.pumpAndSettle();
    expect(pushed.single.name, RouteStrings.expiryAlertsScreen);
    expect(pushed.single.arguments, {'shop_id': 's1'});
  });

  testWidgets('no button for a product that is not on this phone', (
    tester,
  ) async {
    when(() => local.getProduct('p1')).thenAnswer((_) async => null);
    await pump(tester, [
      _n('a', data: {'type': 'stock', 'product_id': 'p1'}),
    ]);
    await tester.tap(find.text('Title a'));
    await tester.pumpAndSettle();
    expect(page(), findsOneWidget);
    expect(action('Open product'), findsNothing);
  });

  testWidgets('another message is a page with no button', (tester) async {
    await pump(tester, [
      _n('a', data: {'type': 'subscription'}),
    ]);
    await tester.tap(find.text('Title a'));
    await tester.pumpAndSettle();
    expect(page(), findsOneWidget);
    expect(
      find.descendant(of: page(), matching: find.byType(DsDock)),
      findsNothing,
    );
  });

  testWidgets('nothing yet is words only', (tester) async {
    await pump(tester, []);
    expect(find.text('No notifications'), findsOneWidget);
    expect(
      find.text('Stock, expiry and account news show up here.'),
      findsOneWidget,
    );
  });
}
