import 'package:amana_pos/features/notification/data/models/notification_item.dart';
import 'package:amana_pos/features/notification/data/models/notifications_unread_vount_response_dto.dart';
import 'package:amana_pos/features/notification/domain/repository/notification_repository.dart';
import 'package:amana_pos/features/notification/data/models/device_registration.dart';
import 'package:fpdart/fpdart.dart';

class NotificationUseCases {
  const NotificationUseCases({required this.repository});
  final NotificationRepository repository;

  Future<Either<String?, NotificationListResponse>> getNotifications({
    int page = 1,
    int pageSize = 20,
    bool cursor = false,
    String? cursorUrl,
  }) => repository.getNotifications(
    page: page,
    pageSize: pageSize,
    cursor: cursor,
    cursorUrl: cursorUrl,
  );

  Future<Either<String?, bool>> registerDevice(DeviceRegistration device) =>
      repository.registerDevice(device);

  Future<Either<String?, bool>> unregisterDevice(String token) =>
      repository.unregisterDevice(token);

  Future<Either<String?, bool>> markRead(String id) => repository.markRead(id);

  Future<Either<String?, bool>> markAllRead() => repository.markAllRead();

  Future<Either<String?, NotificationsUnreadCountResponseDto>>
  getUnreadCount() => repository.getUnreadCount();
}
