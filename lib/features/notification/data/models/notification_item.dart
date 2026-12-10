import 'package:equatable/equatable.dart';

const kNotificationTypes = {
  'info',
  'success',
  'warning',
  'error',
  'sale',
  'stock',
  'subscription',
  'security',
  'system',
};

class NotificationItem extends Equatable {
  final String id;
  final String? title;
  final String? body;
  final String type;
  final bool isRead;
  final DateTime? createdAt;

  /// Language-independent payload (`shop_id`, `product_id`, ...)
  /// used for deep links.
  final Map<String, dynamic> data;

  const NotificationItem({
    required this.id,
    this.title,
    this.body,
    required this.type,
    required this.isRead,
    this.createdAt,
    this.data = const {},
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString(),
      body: (json['body'] ?? json['message'])?.toString(),
      type: (json['notification_type'] ?? json['type'])?.toString() ?? 'info',
      isRead: json['is_read'] as bool? ?? json['read'] as bool? ?? false,
      createdAt: _parseDate(json['created_at'] ?? json['createdAt']),
      data: json['data'] is Map
          ? Map<String, dynamic>.from(json['data'] as Map)
          : const {},
    );
  }

  NotificationItem copyWith({bool? isRead}) {
    return NotificationItem(
      id: id,
      title: title,
      body: body,
      type: type,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
      data: data,
    );
  }

  static DateTime? _parseDate(dynamic raw) {
    if (raw == null) return null;
    return DateTime.tryParse(raw.toString());
  }

  @override
  List<Object?> get props => [id, title, body, type, isRead, createdAt, data];
}

class NotificationListResponse {
  final int count;
  final String? next;
  final List<NotificationItem> results;

  const NotificationListResponse({
    required this.count,
    this.next,
    required this.results,
  });

  factory NotificationListResponse.fromJson(Map<String, dynamic> json) {
    return NotificationListResponse(
      count: json['count'] as int? ?? 0,
      next: json['next']?.toString(),
      results: (json['results'] as List<dynamic>? ?? [])
          .map((e) => NotificationItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  bool get hasMore => next != null && next!.isNotEmpty;
}
