import 'package:amana_pos/features/notification/data/models/notification_item.dart';
import 'package:amana_pos/features/notification/data/models/notifications_unread_vount_response_dto.dart'
    show NotificationsUnreadCountResponseDto;
import 'package:amana_pos/features/notification/data/models/device_registration.dart';
import 'package:fpdart/fpdart.dart';

abstract class NotificationRepository {
  Future<Either<String?, NotificationListResponse>> getNotifications({
    int page = 1,
    int pageSize = 20,
    bool cursor = false,
    String? cursorUrl,
  });

  Future<Either<String?, bool>> registerDevice(DeviceRegistration device);

  Future<Either<String?, bool>> unregisterDevice(String token);

  Future<Either<String?, bool>> markRead(String id);

  Future<Either<String?, bool>> markAllRead();

  Future<Either<String?, NotificationsUnreadCountResponseDto>> getUnreadCount();
}
