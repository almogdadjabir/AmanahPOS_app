import 'package:amana_pos/core/time/business_day.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_state.dart';
import 'package:flutter/material.dart';

/// A calendar day (no time).
typedef DayRange = ({DateTime from, DateTime to});

DateTime _day(int y, int m, int d) => DateTime(y, m, d);

/// The first day of a report week, used by the numbers and the calendar.
const int kReportWeekStart = DateTime.monday;

/// The inclusive days a report [preset] covers when the business day is
/// [today] ([customRange] feeds [ReportPreset.custom]). [offset] counts whole
/// periods back: 0 is the running one, which ends today; older ones are whole.
DayRange resolveRange(
  ReportPreset preset,
  BusinessDay today, {
  required DateTimeRange? customRange,
  int offset = 0,
}) {
  final day = today.date;
  final sinceStart = (day.weekday - kReportWeekStart) % 7;
  final weekStart = today.addDays(-sinceStart - 7 * offset);
  return switch (preset) {
    ReportPreset.today => (
      from: today.addDays(-offset).date,
      to: today.addDays(-offset).date,
    ),
    ReportPreset.yesterday => (
      from: today.addDays(-1).date,
      to: today.addDays(-1).date,
    ),
    ReportPreset.thisWeek => (
      from: weekStart.date,
      to: offset == 0 ? day : weekStart.addDays(6).date,
    ),
    ReportPreset.thisMonth => (
      from: DateTime(day.year, day.month - offset, 1),
      to: offset == 0 ? day : DateTime(day.year, day.month - offset + 1, 0),
    ),
    ReportPreset.custom => (
      from: customRange?.start ?? day,
      to: customRange?.end ?? day,
    ),
  };
}

/// Days in the range, both ends included (immune to DST: counted in UTC).
int rangeDays(DateTime from, DateTime to) =>
    DateTime.utc(
      to.year,
      to.month,
      to.day,
    ).difference(DateTime.utc(from.year, from.month, from.day)).inDays +
    1;

/// The period to compare [from]..[to] with:
/// - today / yesterday / custom: the period of the same length right before;
/// - this week (Monday to today): the same weekdays of last week;
/// - this month (1st to today): the 1st to the same day of last month (cut at
///   its last day). A past month ([offset] > 0) compares with the whole month
///   before it.
DayRange previousRange(
  ReportPreset preset,
  DateTime from,
  DateTime to, {
  int offset = 0,
}) {
  switch (preset) {
    case ReportPreset.thisWeek:
      return (
        from: _day(from.year, from.month, from.day - 7),
        to: _day(to.year, to.month, to.day - 7),
      );
    case ReportPreset.thisMonth:
      final first = _day(from.year, from.month - 1, 1);
      final lastDay = _day(from.year, from.month, 0).day;
      final day = offset > 0 || to.day > lastDay ? lastDay : to.day;
      return (from: first, to: _day(first.year, first.month, day));
    case ReportPreset.today:
    case ReportPreset.yesterday:
    case ReportPreset.custom:
      final n = rangeDays(from, to);
      final prevTo = _day(from.year, from.month, from.day - 1);
      return (
        from: _day(prevTo.year, prevTo.month, prevTo.day - (n - 1)),
        to: prevTo,
      );
  }
}
