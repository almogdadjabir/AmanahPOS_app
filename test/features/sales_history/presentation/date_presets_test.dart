import 'package:amana_pos/core/time/business_day.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/report_range_math.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_history_bloc.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Date presets are cut from the BUSINESS day, never from the device clock.
void main() {
  // A Sunday.
  final today = BusinessDay.parse('2026-11-29');
  DayRange range(ReportPreset p, {DateTimeRange? custom}) =>
      resolveRange(p, today, customRange: custom);

  group('report presets', () {
    test('today and yesterday', () {
      expect(range(ReportPreset.today), (
        from: DateTime(2026, 11, 29),
        to: DateTime(2026, 11, 29),
      ));
      expect(range(ReportPreset.yesterday), (
        from: DateTime(2026, 11, 28),
        to: DateTime(2026, 11, 28),
      ));
    });

    test('this week starts on Monday, this month on the 1st', () {
      expect(range(ReportPreset.thisWeek), (
        from: DateTime(2026, 11, 23),
        to: DateTime(2026, 11, 29),
      ));
      expect(range(ReportPreset.thisMonth), (
        from: DateTime(2026, 11, 1),
        to: DateTime(2026, 11, 29),
      ));
    });

    test('custom uses the picked days, else today', () {
      final custom = DateTimeRange(
        start: DateTime(2026, 11, 3),
        end: DateTime(2026, 11, 5),
      );
      expect(range(ReportPreset.custom, custom: custom), (
        from: DateTime(2026, 11, 3),
        to: DateTime(2026, 11, 5),
      ));
      expect(range(ReportPreset.custom), (
        from: DateTime(2026, 11, 29),
        to: DateTime(2026, 11, 29),
      ));
    });
  });

  group('history date presets', () {
    ({DateTime from, DateTime to})? on(SalesDatePreset p) =>
        SalesHistoryFilters(date: p).rangeOn(today);

    test(
      'any date is no filter',
      () => expect(on(SalesDatePreset.any), isNull),
    );

    test('today, yesterday, last 7 days, month', () {
      expect(on(SalesDatePreset.today), (
        from: DateTime(2026, 11, 29),
        to: DateTime(2026, 11, 29),
      ));
      expect(on(SalesDatePreset.yesterday), (
        from: DateTime(2026, 11, 28),
        to: DateTime(2026, 11, 28),
      ));
      expect(on(SalesDatePreset.last7), (
        from: DateTime(2026, 11, 23),
        to: DateTime(2026, 11, 29),
      ));
      expect(on(SalesDatePreset.month), (
        from: DateTime(2026, 11, 1),
        to: DateTime(2026, 11, 29),
      ));
    });
  });
}
