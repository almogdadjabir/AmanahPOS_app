import 'package:amana_pos/core/api/request_handler.dart';
import 'package:amana_pos/features/notification/data/models/device_registration.dart';
import 'package:amana_pos/features/notification/data/models/notification_item.dart';
import 'package:amana_pos/features/notification/data/repository_impl/notification_repo_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class _MockHandler extends Mock implements RequestHandler {}

void main() {
  late _MockHandler handler;
  late NotificationRepoImpl repo;
  setUp(() {
    handler = _MockHandler();
    repo = NotificationRepoImpl(handler);
    when(
      () => handler.handleGetRequest<NotificationListResponse>(
        any(),
        any(),
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer(
      (_) async => const Right(NotificationListResponse(count: 0, results: [])),
    );
    when(
      () => handler.handlePostRequest<bool>(
        any(),
        any(),
        data: any(named: 'data'),
        silent: any(named: 'silent'),
      ),
    ).thenAnswer((_) async => const Right(true));
  });

  test('page mode sends page + page_size as query params', () async {
    await repo.getNotifications(page: 2);
    verify(
      () => handler.handleGetRequest<NotificationListResponse>(
        'api/v1/notifications/',
        any(),
        queryParameters: {'page': 2, 'page_size': 20},
      ),
    ).called(1);
  });

  test('cursor first page asks for pagination=cursor', () async {
    await repo.getNotifications(cursor: true);
    verify(
      () => handler.handleGetRequest<NotificationListResponse>(
        'api/v1/notifications/',
        any(),
        queryParameters: {'pagination': 'cursor', 'page_size': 20},
      ),
    ).called(1);
  });

  test('cursor next url is requested verbatim, no extra params', () async {
    const next = 'https://x/api/v1/notifications/?cursor=abc&page_size=20';
    await repo.getNotifications(cursor: true, cursorUrl: next);
    verify(
      () => handler.handleGetRequest<NotificationListResponse>(next, any()),
    ).called(1);
  });

  test('cursor response without count parses', () {
    final r = NotificationListResponse.fromJson({
      'next': null,
      'previous': null,
      'results': [],
    });
    expect(r.hasMore, isFalse);
  });

  test('registration payload', () {
    final j = const DeviceRegistration(
      deviceId: 'd1',
      deviceName: 'iPhone 16 Pro',
      token: 'tok',
      platform: 'ios',
    ).toJson();
    expect(j['device_id'], 'd1');
    expect(j['device_name'], 'iPhone 16 Pro');
    expect(j['token'], 'tok');
    expect(j['fcm_token'], 'tok');
    expect(j.containsKey('language'), isFalse);
  });
}
