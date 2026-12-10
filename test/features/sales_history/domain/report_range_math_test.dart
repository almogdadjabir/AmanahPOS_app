import 'package:amana_pos/core/time/business_day.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/report_range_math.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Thursday 10 December 2026.
  final today = BusinessDay.fromDate(DateTime(2026, 12, 10));
  DayRange range(ReportPreset p, int offset) =>
      resolveRange(p, today, customRange: null, offset: offset);

  test('older days, weeks and months are whole periods', () {
    expect(range(ReportPreset.today, 2).from, DateTime(2026, 12, 8));
    expect(range(ReportPreset.thisWeek, 0), (
      from: DateTime(2026, 12, 7),
      to: DateTime(2026, 12, 10),
    ));
    expect(range(ReportPreset.thisWeek, 1), (
      from: DateTime(2026, 11, 30),
      to: DateTime(2026, 12, 6),
    ));
    expect(range(ReportPreset.thisMonth, 1), (
      from: DateTime(2026, 11, 1),
      to: DateTime(2026, 11, 30),
    ));
  });

  test('a past month compares with the whole month before it', () {
    final r = range(ReportPreset.thisMonth, 1);
    expect(previousRange(ReportPreset.thisMonth, r.from, r.to, offset: 1), (
      from: DateTime(2026, 10, 1),
      to: DateTime(2026, 10, 31),
    ));
  });
}
