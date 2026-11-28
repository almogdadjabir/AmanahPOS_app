import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_state.dart';

/// A calendar day (no time).
typedef DayRange = ({DateTime from, DateTime to});

DateTime _day(int y, int m, int d) => DateTime(y, m, d);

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
///   its last day).
DayRange previousRange(ReportPreset preset, DateTime from, DateTime to) {
  switch (preset) {
    case ReportPreset.thisWeek:
      return (
        from: _day(from.year, from.month, from.day - 7),
        to: _day(to.year, to.month, to.day - 7),
      );
    case ReportPreset.thisMonth:
      final first = _day(from.year, from.month - 1, 1);
      final lastDay = _day(from.year, from.month, 0).day;
      final day = to.day < lastDay ? to.day : lastDay;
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
