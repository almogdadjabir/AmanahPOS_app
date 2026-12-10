import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/pairing/domain/pairing_service.dart';
import 'package:flutter/widgets.dart';

/// A till that synced in the last day is "on".
bool tillIsFresh(Till till, DateTime now) {
  final last = till.lastSync;
  return last != null && now.difference(last).inHours < 24;
}

String tillName(BuildContext context, Till till) =>
    till.name.isEmpty ? context.tr.plDeviceFallback : till.name;

/// "just now", "2 min ago", "3 h ago", "4 days ago".
String tillAgo(BuildContext context, DateTime when, DateTime now) {
  final tr = context.tr;
  final d = now.difference(when);
  if (d.inMinutes < 1) return tr.tlAgoNow;
  if (d.inHours < 1) return tr.tlAgoMin(d.inMinutes);
  if (d.inDays < 1) return tr.tlAgoHour(d.inHours);
  return tr.tmDaysAgo(d.inDays);
}

/// "Synced 2 min ago" / "Not synced for 3 days" / "Not synced yet".
String tillSyncText(BuildContext context, Till till, DateTime now) {
  final tr = context.tr;
  final last = till.lastSync;
  if (last == null) return tr.tlNeverSynced;
  if (!tillIsFresh(till, now)) {
    return tr.tlNotSyncedDays(now.difference(last).inDays);
  }
  return tr.tlSynced(tillAgo(context, last, now));
}

/// The green (synced) or grey dot before the sync state.
class TillDot extends StatelessWidget {
  const TillDot({super.key, required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Container(
      width: ds.space(8),
      height: ds.space(8),
      margin: EdgeInsetsDirectional.only(end: ds.space(6)),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: on
            ? ds.color.systemPositiveBackgroundPrimary
            : ds.color.globalForegroundDisabled,
      ),
    );
  }
}
