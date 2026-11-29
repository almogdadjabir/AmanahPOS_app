import 'dart:async';

import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/core/time/business_day.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // 2026-11-28 22:30Z: already the 29th in Khartoum (UTC+2).
  final instant = DateTime.utc(2026, 11, 28, 22, 30);

  BusinessClock clockIn(String? zone, {DateTime? now}) =>
      BusinessClock(timezone: () => zone, now: () => now ?? instant);

  test('falls back to the default zone until the business zone is known', () {
    expect(clockIn(null).zone, BusinessDay.defaultZone);
    expect(clockIn('UTC').zone, 'UTC');
  });

  test('today is the business day, not the UTC day', () {
    expect(clockIn('Africa/Khartoum').today().iso, '2026-11-29');
    expect(clockIn('UTC').today().iso, '2026-11-28');
    expect(clockIn('Asia/Dubai').today().iso, '2026-11-29');
  });

  test('dayOf buckets an instant into its business day', () {
    final clock = clockIn('Africa/Khartoum');
    expect(clock.dayOf(DateTime.utc(2026, 11, 28, 21, 59)).iso, '2026-11-28');
    expect(clock.dayOf(DateTime.utc(2026, 11, 28, 22)).iso, '2026-11-29');
  });

  test('toBusinessWallTime shows the clock face of the business', () {
    final wall = clockIn('Africa/Khartoum').toBusinessWallTime(instant);
    expect(
      (wall.year, wall.month, wall.day, wall.hour, wall.minute),
      (2026, 11, 29, 0, 30),
    );
  });

  test('daysAgo counts business days between an instant and today', () {
    final clock = clockIn('Africa/Khartoum');
    expect(clock.daysAgo(DateTime.utc(2026, 11, 28, 22, 5)), 0);
    expect(clock.daysAgo(DateTime.utc(2026, 11, 28, 21, 55)), 1);
    expect(clock.daysAgo(DateTime.utc(2026, 11, 20, 10)), 9);
  });

  test('zoneChanges emits the resolved zone when the business zone moves', () {
    final source = StreamController<String?>.broadcast();
    final clock = BusinessClock(
      timezone: () => null,
      timezoneChanges: source.stream,
    );
    expectLater(
      clock.zoneChanges,
      emitsInOrder([BusinessDay.defaultZone, 'Asia/Dubai']),
    );
    source
      ..add(null)
      ..add('Asia/Dubai');
    addTearDown(source.close);
  });

  test('BusinessDay.date and daysSince', () {
    final a = BusinessDay.parse('2026-12-01');
    final b = BusinessDay.parse('2026-11-28');
    expect(a.date, DateTime(2026, 12, 1));
    expect(a.daysSince(b), 3);
    expect(b.daysSince(a), -3);
  });
}
