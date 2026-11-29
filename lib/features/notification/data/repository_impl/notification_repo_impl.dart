import 'package:amana_pos/core/api/request_handler.dart';
import 'package:amana_pos/features/notification/data/models/device_registration.dart';
import 'package:amana_pos/features/notification/data/models/notification_item.dart';
import 'package:amana_pos/features/notification/data/models/notifications_unread_vount_response_dto.dart';
import 'package:amana_pos/features/notification/domain/repository/notification_repository.dart';
import 'package:fpdart/fpdart.dart';

class NotificationRepoImpl extends NotificationRepository {
  NotificationRepoImpl(this._requestHandler);
  final RequestHandler _requestHandler;

  @override
  Future<Either<String?, NotificationListResponse>> getNotifications({
    int page = 1,
    int pageSize = 20,
    bool cursor = false,
    String? cursorUrl,
  }) {
    NotificationListResponse parse(dynamic json) =>
        NotificationListResponse.fromJson(json as Map<String, dynamic>);

    // Keyset mode: follow the server's opaque `next` verbatim.
    if (cursorUrl != null && cursorUrl.isNotEmpty) {
      return _requestHandler.handleGetRequest(cursorUrl, parse);
    }
    return _requestHandler.handleGetRequest(
      'api/v1/notifications/',
      parse,
      queryParameters: {
        if (cursor) 'pagination': 'cursor' else 'page': page,
        'page_size': pageSize,
      },
    );
  }

  @override
  Future<Either<String?, bool>> registerDevice(DeviceRegistration device) {
    return _requestHandler.handlePostRequest<bool>(
      'api/v1/notifications/devices/register/',
      (_) => true,
      data: device.toJson(),
      silent: true,
    );
  }

  @override
  Future<Either<String?, bool>> unregisterDevice(String token) {
    return _requestHandler.handlePostRequest<bool>(
      'api/v1/notifications/devices/unregister/',
      (_) => true,
      data: {'token': token, 'fcm_token': token},
      silent: true,
    );
  }

  @override
  Future<Either<String?, bool>> markRead(String id) {
    return _requestHandler.handlePatchRequest<bool>(
      'api/v1/notifications/$id/read/',
      (_) => true,
    );
  }

  @override
  Future<Either<String?, bool>> markAllRead() {
    return _requestHandler.handlePostRequest<bool>(
      'api/v1/notifications/mark-all-read/',
      (_) => true,
    );
  }

  @override
  Future<Either<String?, NotificationsUnreadCountResponseDto>>
  getUnreadCount() {
    return _requestHandler.handleGetRequest(
      'api/v1/notifications/unread-count/',
      (json) => NotificationsUnreadCountResponseDto.fromJson(
        json as Map<String, dynamic>,
      ),
      silent: true,
    );
  }
}
