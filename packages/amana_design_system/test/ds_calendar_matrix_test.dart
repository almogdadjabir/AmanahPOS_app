// Every calendar configuration, in every theme mode and both type scales, at
// the widths the host actually uses. A 7-column grid of 44pt cells is the
// likeliest thing in the design system to overflow at the large accessibility
// scale, so this is the test that matters most here.
import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _weekdays = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];

const _legend = [
  DsCalendarLegendEntry(DsCalendarIndicator.positive, 'Available'),
  DsCalendarLegendEntry(DsCalendarIndicator.negative, 'Booked'),
];

// Deliberately long, to stand in for a Russian or Karakalpak translation.
const _longLegend = [
  DsCalendarLegendEntry(DsCalendarIndicator.positive, 'Свободные места есть'),
  DsCalendarLegendEntry(DsCalendarIndicator.negative, 'Полностью забронировано'),
];

/// July 2025 starting Monday: 30 June, 1..31 July, 1..3 August — 35 cells.
List<DsCalendarDay> _july({bool indicators = true}) => [
  DsCalendarDay(date: DateTime(2025, 6, 30), isDisabled: true),
  for (var d = 1; d <= 31; d++)
    DsCalendarDay(
      date: DateTime(2025, 7, d),
      indicators: !indicators
          ? const []
          : switch (d % 3) {
              0 => const [DsCalendarIndicator.negative],
              1 => const [DsCalendarIndicator.positive, DsCalendarIndicator.negative],
              _ => const [DsCalendarIndicator.positive],
            },
    ),
  for (var d = 1; d <= 3; d++) DsCalendarDay(date: DateTime(2025, 8, d), isDisabled: true),
];

Map<String, DsCalendar> configurations() => {
  'single, nothing selected': DsCalendar.single(
    monthLabel: 'July 2025',
    weekdayLabels: _weekdays,
    days: _july(),
  ),
  'single, selected and today': DsCalendar.single(
    monthLabel: 'July 2025',
    weekdayLabels: _weekdays,
    days: _july(),
    today: DateTime(2025, 7, 16),
    selectedDate: DateTime(2025, 7, 18),
    legend: _legend,
    previousMonthLabel: 'Previous',
    nextMonthLabel: 'Next',
    onPreviousMonth: _noop,
    onNextMonth: _noop,
    onDaySelected: _pick,
  ),
  'single, no month header': DsCalendar.single(
    weekdayLabels: _weekdays,
    days: _july(),
    today: DateTime(2025, 7, 16),
    legend: _legend,
  ),
  'single, no indicators, no legend': DsCalendar.single(
    monthLabel: 'July 2025',
    weekdayLabels: _weekdays,
    days: _july(indicators: false),
    selectedDate: DateTime(2025, 7, 18),
  ),
  'single, long month label': DsCalendar.single(
    monthLabel: 'Сентябрь 2025 года',
    weekdayLabels: _weekdays,
    days: _july(),
    onPreviousMonth: _noop,
    onNextMonth: _noop,
  ),
  'single, long legend copy': DsCalendar.single(
    monthLabel: 'July 2025',
    weekdayLabels: _weekdays,
    days: _july(),
    legend: _longLegend,
  ),
  'range within one week': DsCalendar.range(
    monthLabel: 'July 2025',
    weekdayLabels: _weekdays,
    days: _july(),
    rangeStart: DateTime(2025, 7, 8),
    rangeEnd: DateTime(2025, 7, 11),
    legend: _legend,
    onDaySelected: _pick,
  ),
  'range spanning weeks': DsCalendar.range(
    monthLabel: 'July 2025',
    weekdayLabels: _weekdays,
    days: _july(),
    today: DateTime(2025, 7, 16),
    rangeStart: DateTime(2025, 7, 3),
    rangeEnd: DateTime(2025, 7, 24),
    legend: _legend,
    onPreviousMonth: _noop,
    onNextMonth: _noop,
    onDaySelected: _pick,
  ),
  'range with only a start': DsCalendar.range(
    monthLabel: 'July 2025',
    weekdayLabels: _weekdays,
    days: _july(),
    rangeStart: DateTime(2025, 7, 9),
    onDaySelected: _pick,
  ),
  'range of one day': DsCalendar.range(
    monthLabel: 'July 2025',
    weekdayLabels: _weekdays,
    days: _july(),
    rangeStart: DateTime(2025, 7, 9),
    rangeEnd: DateTime(2025, 7, 9),
  ),
  'range across the disabled edges': DsCalendar.range(
    monthLabel: 'July 2025',
    weekdayLabels: _weekdays,
    days: _july(),
    rangeStart: DateTime(2025, 6, 30),
    rangeEnd: DateTime(2025, 8, 3),
    legend: _legend,
  ),
};

void main() {
  // 320 = the narrowest phone we support, and the case most likely to break:
  // 7 columns plus gutters inside a 16pt-padded card. 358 = a 390pt phone
  // less the page gutters. 768 = tablet-ish.
  for (final width in [320.0, 358.0, 768.0]) {
    for (final mode in DsThemeMode.values) {
      for (final scale in DsTypeScale.values) {
        testWidgets('calendar lays out at ${width.toInt()}pt / $mode / $scale', (tester) async {
          for (final entry in configurations().entries) {
            await tester.pumpWidget(
              MaterialApp(
                theme: dsThemeData(mode: mode, scale: scale),
                home: Scaffold(
                  body: SingleChildScrollView(
                    child: Center(
                      child: SizedBox(width: width, child: entry.value),
                    ),
                  ),
                ),
              ),
            );
            await tester.pump();

            expect(
              tester.takeException(),
              isNull,
              reason: '${entry.key} overflows at ${width}pt / $mode / $scale',
            );
          }
        });
      }
    }
  }

  testWidgets('every brand renders the calendar', (tester) async {
    for (final brand in DsBrand.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
          home: DsBrandScope(
            brand: brand,
            child: Scaffold(
              body: SizedBox(
                width: 358,
                child: DsCalendar.range(
                  monthLabel: 'July 2025',
                  weekdayLabels: _weekdays,
                  days: _july(),
                  today: DateTime(2025, 7, 16),
                  rangeStart: DateTime(2025, 7, 3),
                  rangeEnd: DateTime(2025, 7, 24),
                  legend: _legend,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'calendar fails under $brand');
    }
  });
}

void _noop() {}

void _pick(DateTime _) {}
