import 'package:amana_pos/core/time/business_day.dart';

/// Whole business days left on a subscription.
///
/// The server's `days_remaining` is a snapshot taken when the business was
/// last fetched, and the app caches it offline. Showing it as-is made the
/// number go stale (343 before sign-out, 341 after sign-in) and differ by
/// screen. The end date is the stable fact, so the count is recomputed from
/// it against the business day; the snapshot is only the fallback when the
/// end date is missing or unreadable.
int subscriptionDaysLeft({
  required String? endDate,
  required int? serverDaysRemaining,
  required BusinessDay today,
  required String? zone,
}) {
  final end = _endDay(endDate, zone);
  if (end == null) return serverDaysRemaining ?? 0;
  final left = end.daysSince(today);
  return left < 0 ? 0 : left;
}

/// The business day the plan ends on, or null when unreadable.
BusinessDay? subscriptionEndDay(String? endDate, String? zone) =>
    _endDay(endDate, zone);

BusinessDay? _endDay(String? endDate, String? zone) {
  final text = endDate?.trim() ?? '';
  if (text.isEmpty) return null;
  // A bare date is already a business calendar day; an instant is not.
  if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text)) {
    return BusinessDay.parse(text);
  }
  final instant = DateTime.tryParse(text);
  return instant == null ? null : BusinessDay.of(instant, zone);
}
