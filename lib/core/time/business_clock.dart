import 'dart:async';

import 'package:get_it/get_it.dart';

import 'package:amana_pos/core/features/business_features.dart';
import 'package:amana_pos/core/time/business_day.dart';

/// The ONE answer to "what day / what time is it for this business".
///
/// Every screen that buckets, filters or labels by day goes through here, so
/// Home, Reports and History can never disagree: the device's own timezone
/// is never consulted. The zone is the business's (`BusinessFeatures
/// .timezone`), falling back to [BusinessDay.defaultZone] until it is known.
class BusinessClock {
  BusinessClock({
    required String? Function() timezone,
    Stream<String?>? timezoneChanges,
    DateTime Function()? now,
  }) : _timezone = timezone,
       _timezoneChanges = timezoneChanges ?? const Stream.empty(),
       _now = now ?? DateTime.now;

  /// Follows the business row: the zone is read live and changes when the
  /// row syncs.
  factory BusinessClock.fromFeatures(
    BusinessFeaturesService features, {
    DateTime Function()? now,
  }) => BusinessClock(
    timezone: () => features.current.timezone,
    timezoneChanges: features.changes.map((f) => f.timezone).distinct(),
    now: now,
  );

  final String? Function() _timezone;
  final Stream<String?> _timezoneChanges;
  final DateTime Function() _now;

  /// The business zone name now in force.
  String get zone => _timezone() ?? BusinessDay.defaultZone;

  /// Emits the zone in force whenever the business zone may have changed.
  Stream<String> get zoneChanges =>
      _timezoneChanges.map((tz) => tz ?? BusinessDay.defaultZone);

  /// The current instant.
  DateTime now() => _now();

  /// The business day it is now.
  BusinessDay today() => dayOf(now());

  /// The business day containing [instant].
  BusinessDay dayOf(DateTime instant) => BusinessDay.of(instant, zone);

  /// Whole business days between [instant]'s day and today (0 = today).
  int daysAgo(DateTime instant) => today().daysSince(dayOf(instant));

  /// [instant] as the wall clock of the business. The result is flagged UTC
  /// only so no device offset is applied: read its fields, never convert it.
  DateTime toBusinessWallTime(DateTime instant) =>
      instant.toUtc().add(BusinessDay.offsetOf(zone));
}

/// The business wall clock now (see [BusinessClock.toBusinessWallTime]): its
/// y/m/d fields are the business day, whatever the device timezone. Falls
/// back to the device clock where no [BusinessClock] is registered (tests).
/// Read its fields only; never convert it.
DateTime Function() businessWallNowOf(BusinessClock? clock) =>
    () =>
        clock == null ? DateTime.now() : clock.toBusinessWallTime(clock.now());

/// [businessWallNowOf] for the registered [BusinessClock].
DateTime businessWallNow() => businessWallNowOf(
  GetIt.instance.isRegistered<BusinessClock>()
      ? GetIt.instance<BusinessClock>()
      : null,
)();
