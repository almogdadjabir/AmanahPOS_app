import 'dart:async';

import 'package:amana_pos/common/services/local/local_storage.dart';
import 'package:amana_pos/config/constants.dart';
import 'package:amana_pos/features/notification/data/models/notification_item.dart';
import 'package:amana_pos/features/notification/data/models/notifications_unread_vount_response_dto.dart';
import 'package:amana_pos/features/notification/domain/usecase/notification_usecases.dart';
import 'package:amana_pos/features/notification/presentation/bloc/notification_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class _MockUseCases extends Mock implements NotificationUseCases {}

class _MockCache extends Mock implements CacheStorage {}

NotificationItem _n(String id, {bool read = false}) =>
    NotificationItem(id: id, title: id, type: 'info', isRead: read);

NotificationListResponse _page(List<NotificationItem> items) =>
    NotificationListResponse(count: items.length, results: items);

void main() {
  late _MockUseCases useCases;
  late _MockCache cache;

  setUp(() {
    useCases = _MockUseCases();
    cache = _MockCache();
    when(() => cache.save(any(), any())).thenAnswer((_) async => true);
    when(() => cache.getValue(any())).thenAnswer((_) async => null);
    // Signed in with a business: the badge call is allowed.
    when(
      () => cache.getValue(Constants.authToken),
    ).thenAnswer((_) async => 't');
    when(
      () => cache.getValue(Constants.xTenantID),
    ).thenAnswer((_) async => 'b');
    when(() => useCases.getUnreadCount()).thenAnswer(
      (_) async => Right(NotificationsUnreadCountResponseDto(unreadCount: 1)),
    );
  });

  NotificationBloc build() =>
      NotificationBloc(useCases: useCases, cacheStorage: cache);

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 20));

  test('a later unread-count load still refreshes the badge', () async {
    final bloc = build();
    bloc.add(const OnLoadUnreadCount());
    await settle();
    expect(bloc.state.unreadCount, 1);
    expect(
      bloc.state.unreadCountStatus,
      isNot(NotificationUnreadCountStatus.loading),
    );

    when(() => useCases.getUnreadCount()).thenAnswer(
      (_) async => Right(NotificationsUnreadCountResponseDto(unreadCount: 4)),
    );
    bloc.add(const OnLoadUnreadCount());
    await settle();
    expect(bloc.state.unreadCount, 4);
    await bloc.close();
  });

  test(
    'after a reset the next account never sees the old cached count',
    () async {
      // The previous account left 14 in the cache. A real cache: reads see saves.
      final store = <String, String?>{
        'notification_unread_count': '14',
        Constants.authToken: 't',
        Constants.xTenantID: 'b',
      };
      when(() => cache.save(any(), any())).thenAnswer((i) async {
        store[i.positionalArguments[0] as String] =
            i.positionalArguments[1] as String?;
        return true;
      });
      when(
        () => cache.getValue(any()),
      ).thenAnswer((i) async => store[i.positionalArguments[0] as String]);
      // The server is slow: only the cache could put 14 on the badge meanwhile.
      final gate =
          Completer<Either<String?, NotificationsUnreadCountResponseDto>>();
      when(() => useCases.getUnreadCount()).thenAnswer((_) => gate.future);

      final bloc = build();
      final seen = <int>[];
      final sub = bloc.stream.listen((s) => seen.add(s.unreadCount));

      bloc
        ..add(const OnNotificationReset())
        ..add(const OnLoadUnreadCount());
      await settle();
      expect(seen, isNot(contains(14)), reason: 'old account count leaked');

      gate.complete(Right(NotificationsUnreadCountResponseDto(unreadCount: 1)));
      await settle();
      expect(bloc.state.unreadCount, 1);
      await sub.cancel();
      await bloc.close();
    },
  );

  test('first load shows a skeleton state, a reload keeps the list', () async {
    when(
      () => useCases.getNotifications(cursor: true),
    ).thenAnswer((_) async => Right(_page([_n('a'), _n('b')])));
    final bloc = build();
    final seen = <NotificationState>[];
    final sub = bloc.stream.listen(seen.add);

    bloc.add(const OnNotificationInitial(force: true));
    await settle();
    expect(seen.first.status, NotificationStatus.loading);
    expect(bloc.state.notifications, hasLength(2));

    seen.clear();
    final gate = Completer<Either<String?, NotificationListResponse>>();
    when(
      () => useCases.getNotifications(cursor: true),
    ).thenAnswer((_) => gate.future);
    bloc.add(const OnNotificationInitial(force: true));
    await settle();
    // Silent: no loading status, the list stays, a refreshing flag is up.
    expect(bloc.state.status, NotificationStatus.success);
    expect(bloc.state.isRefreshing, isTrue);
    expect(bloc.state.notifications, hasLength(2));
    expect(seen.every((s) => s.status != NotificationStatus.loading), isTrue);

    gate.complete(Right(_page([_n('a'), _n('b'), _n('c')])));
    await settle();
    expect(bloc.state.isRefreshing, isFalse);
    expect(bloc.state.notifications, hasLength(3));
    await sub.cancel();
    await bloc.close();
  });

  test('a failed silent reload keeps the list and shows no raw code', () async {
    when(
      () => useCases.getNotifications(cursor: true),
    ).thenAnswer((_) async => Right(_page([_n('a')])));
    final bloc = build();
    bloc.add(const OnNotificationInitial(force: true));
    await settle();

    when(() => useCases.getNotifications(cursor: true)).thenAnswer(
      (_) async => const Left('Server busy.\n(SERVICE_UNAVAILABLE · req_9)'),
    );
    bloc.add(const OnNotificationInitial(force: true));
    await settle();
    expect(bloc.state.status, NotificationStatus.success);
    expect(bloc.state.isRefreshing, isFalse);
    expect(bloc.state.notifications, hasLength(1));
    expect(bloc.state.error, 'Server busy.');
    await bloc.close();
  });

  test('a failed first load has the clean message', () async {
    when(
      () => useCases.getNotifications(cursor: true),
    ).thenAnswer((_) async => const Left('Offline.\n(NETWORK_ERROR)'));
    final bloc = build();
    bloc.add(const OnNotificationInitial(force: true));
    await settle();
    expect(bloc.state.status, NotificationStatus.failure);
    expect(bloc.state.error, 'Offline.');
    await bloc.close();
  });

  test('mark read that the server refuses is put back', () async {
    when(
      () => useCases.getNotifications(cursor: true),
    ).thenAnswer((_) async => Right(_page([_n('a'), _n('b')])));
    when(
      () => useCases.markRead('a'),
    ).thenAnswer((_) async => const Left('no'));
    final bloc = build();
    bloc.add(const OnNotificationInitial(force: true));
    await settle();
    final before = bloc.state.unreadCount;

    bloc.add(const OnMarkNotificationRead('a'));
    await settle();
    expect(bloc.state.notifications.first.isRead, isFalse);
    expect(bloc.state.unreadCount, before);
    await bloc.close();
  });

  test(
    'mark all read that the server refuses restores what was unread',
    () async {
      when(
        () => useCases.getNotifications(cursor: true),
      ).thenAnswer((_) async => Right(_page([_n('a'), _n('b', read: true)])));
      when(
        () => useCases.markAllRead(),
      ).thenAnswer((_) async => const Left(null));
      final bloc = build();
      bloc.add(const OnNotificationInitial(force: true));
      await settle();
      final before = bloc.state.unreadCount;

      bloc.add(const OnMarkAllNotificationsRead());
      await settle();
      expect(bloc.state.notifications.map((n) => n.isRead), [false, true]);
      expect(bloc.state.unreadCount, before);
      await bloc.close();
    },
  );

  test('load more follows the server cursor verbatim', () async {
    const next = 'https://x/api/v1/notifications/?cursor=abc&page_size=20';
    when(() => useCases.getNotifications(cursor: true)).thenAnswer(
      (_) async => Right(
        NotificationListResponse(count: 0, next: next, results: [_n('a')]),
      ),
    );
    when(
      () => useCases.getNotifications(cursor: true, cursorUrl: next),
    ).thenAnswer((_) async => Right(_page([_n('b')])));
    final bloc = build();
    bloc.add(const OnNotificationInitial(force: true));
    await settle();
    expect(bloc.state.hasMore, isTrue);
    bloc.add(const OnLoadMoreNotifications());
    await settle();
    expect(bloc.state.notifications.map((n) => n.id), ['a', 'b']);
    expect(bloc.state.hasMore, isFalse);
    verify(
      () => useCases.getNotifications(cursor: true, cursorUrl: next),
    ).called(1);
  });

  test(
    'no business stored yet (sign-in loading it): no unread-count call',
    () async {
      when(
        () => cache.getValue(Constants.xTenantID),
      ).thenAnswer((_) async => null);
      final bloc = build()..add(const OnLoadUnreadCount());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      verifyNever(() => useCases.getUnreadCount());
      await bloc.close();
    },
  );
}
