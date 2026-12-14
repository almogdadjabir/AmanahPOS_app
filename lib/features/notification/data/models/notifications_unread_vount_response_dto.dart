class NotificationsUnreadCountResponseDto {
  int? unreadCount;

  NotificationsUnreadCountResponseDto({this.unreadCount});

  /// The count under `unread_count`, `count` (what docs/notifications.md
  /// documents) or inside a `data` envelope: a badge that silently stays at 0
  /// because of a key name is worse than being lenient here.
  NotificationsUnreadCountResponseDto.fromJson(Map<String, dynamic> json) {
    final inner = json['data'];
    final src = inner is Map<String, dynamic> ? inner : json;
    final raw = src['unread_count'] ?? src['count'];
    unreadCount = raw is int ? raw : int.tryParse('$raw');
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['unread_count'] = unreadCount;
    return data;
  }
}
