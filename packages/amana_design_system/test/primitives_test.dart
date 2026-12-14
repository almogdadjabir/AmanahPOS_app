// packages/amana_design_system/test/primitives_test.dart
import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget wrap(Widget child, {DsThemeMode mode = DsThemeMode.light}) => MaterialApp(
  theme: dsThemeData(mode: mode, scale: DsTypeScale.regular),
  // Pinned so size assertions measure the reference tokens, not the
  // 800pt test harness scaled up. See DsMetrics.
  home: DsScaleScope.fixed(scale: 1, child: Scaffold(body: child)),
);

void main() {
  testWidgets('DsText applies the role style and token colour', (tester) async {
    await tester.pumpWidget(wrap(const DsText.body('Hisobim')));
    final text = tester.widget<Text>(find.text('Hisobim'));

    expect(text.style!.fontSize, 17);
    expect(text.style!.fontFamily, DsFont.family);
    expect(text.style!.color, DsColors.light.globalForegroundPrimary);
    expect(text.style!.leadingDistribution, TextLeadingDistribution.even);
  });

  testWidgets('DsText role constructors differ in size', (tester) async {
    await tester.pumpWidget(
      wrap(const Column(children: [DsText.title1('a'), DsText.caption2('b')])),
    );
    expect(tester.widget<Text>(find.text('a')).style!.fontSize, 32);
    expect(tester.widget<Text>(find.text('b')).style!.fontSize, 11);
  });

  testWidgets('DsText colour override wins', (tester) async {
    await tester.pumpWidget(wrap(const DsText.body('x', color: Color(0xFFAABBCC))));
    expect(tester.widget<Text>(find.text('x')).style!.color, const Color(0xFFAABBCC));
  });

  testWidgets('DsText follows the active mode', (tester) async {
    await tester.pumpWidget(wrap(const DsText.body('y'), mode: DsThemeMode.dark));
    expect(tester.widget<Text>(find.text('y')).style!.color, DsColors.dark.globalForegroundPrimary);
  });

  testWidgets('DsSurface paints the level it is given', (tester) async {
    await tester.pumpWidget(
      wrap(const DsSurface(level: DsSurfaceLevel.elevated, child: SizedBox(width: 10, height: 10))),
    );
    final container = tester.widget<Container>(find.byType(Container).first);
    final decoration = container.decoration! as ShapeDecoration;
    expect(decoration.color, DsColors.light.globalBackgroundElevated);
  });

  testWidgets('DsGap uses token spacing', (tester) async {
    await tester.pumpWidget(wrap(const Column(children: [DsGap.v(DsSpace.md)])));
    expect(tester.widget<SizedBox>(find.byType(SizedBox).first).height, 16);
  });

  testWidgets('DsScrim uses the overlay tokens', (tester) async {
    await tester.pumpWidget(wrap(const DsScrim(child: SizedBox.shrink())));
    final container = tester.widget<Container>(find.byType(Container).first);
    expect((container.decoration! as BoxDecoration).color, DsColors.light.overlayScrim);
  });

  testWidgets('DsDivider uses the muted background token', (tester) async {
    await tester.pumpWidget(wrap(const DsDivider()));
    expect(
      tester.widget<Divider>(find.byType(Divider)).color,
      DsColors.light.globalBackgroundMuted,
    );
  });

  testWidgets('DsStatusView.loading paints on the base background token', (tester) async {
    await tester.pumpWidget(
      wrap(
        const SizedBox(
          width: 402,
          height: 874,
          child: DsStatusView.loading(semanticLabel: 'Processing'),
        ),
        mode: DsThemeMode.dark,
      ),
    );
    await tester.pump();

    final box = tester.widget<ColoredBox>(
      find.descendant(of: find.byType(DsStatusView), matching: find.byType(ColoredBox)).first,
    );
    expect(box.color, DsColors.dark.globalBackgroundBase);
  });

  testWidgets('DsStatusView carries the caller-supplied semantics label', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      wrap(
        const SizedBox(
          width: 402,
          height: 874,
          child: DsStatusView.loading(semanticLabel: 'Tolov amalga oshirilmoqda'),
        ),
      ),
    );
    await tester.pump();

    expect(find.bySemanticsLabel('Tolov amalga oshirilmoqda'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('DsStatusView.success renders caller content and action', (tester) async {
    await tester.pumpWidget(
      wrap(
        const SizedBox(
          width: 402,
          height: 874,
          child: DsStatusView.success(
            semanticLabel: 'Sent',
            content: DsText.title1('5 000 000'),
            action: DsButton.primary(onPressed: null, label: 'Yopish'),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('5 000 000'), findsOneWidget);
    expect(find.text('Yopish'), findsOneWidget);
  });

  testWidgets('DsStatusView.loading has no content to render', (tester) async {
    await tester.pumpWidget(
      wrap(
        const SizedBox(
          width: 402,
          height: 874,
          child: DsStatusView.loading(semanticLabel: 'Processing'),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(DsButton), findsNothing);
    expect(find.byType(DsText), findsNothing);
  });

  testWidgets('DsStatusView.failure renders without content', (tester) async {
    await tester.pumpWidget(
      wrap(
        const SizedBox(
          width: 402,
          height: 874,
          child: DsStatusView.failure(
            semanticLabel: 'Xatolik',
            action: DsButton.primary(onPressed: null, label: 'Yopish'),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Yopish'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('DsStatusView follows the active mode rather than pinning dark', (tester) async {
    for (final mode in [DsThemeMode.light, DsThemeMode.dark]) {
      await tester.pumpWidget(
        wrap(
          const SizedBox(
            width: 402,
            height: 874,
            child: DsStatusView.loading(semanticLabel: 'Processing'),
          ),
          mode: mode,
        ),
      );
      // MaterialApp lerps its theme and DsTheme.lerp snaps at t >= 0.5, so a
      // single pump would still report the previous mode.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final box = tester.widget<ColoredBox>(
        find.descendant(of: find.byType(DsStatusView), matching: find.byType(ColoredBox)).first,
      );
      final expected = mode == DsThemeMode.light
          ? DsColors.light.globalBackgroundBase
          : DsColors.dark.globalBackgroundBase;
      expect(box.color, expected, reason: 'status view should track $mode');
    }
  });

  testWidgets('DsCalendar renders the caller weekday labels and every day', (tester) async {
    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: 360,
          child: DsCalendar.single(
            monthLabel: 'July 2025',
            weekdayLabels: _calendarWeekdays,
            days: _julyDays(),
          ),
        ),
      ),
    );

    for (final label in _calendarWeekdays) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('July 2025'), findsOneWidget);
    // 30 June and 30 July both render "30".
    expect(find.text('30'), findsNWidgets(2));
    expect(find.text('16'), findsOneWidget);
  });

  testWidgets('DsCalendar reports the tapped date', (tester) async {
    DateTime? picked;
    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: 360,
          child: DsCalendar.single(
            monthLabel: 'July 2025',
            weekdayLabels: _calendarWeekdays,
            days: _julyDays(),
            onDaySelected: (date) => picked = date,
          ),
        ),
      ),
    );

    await tester.tap(find.text('18'));
    expect(picked, DateTime(2025, 7, 18));
  });

  testWidgets('DsCalendar ignores taps on disabled days', (tester) async {
    DateTime? picked;
    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: 360,
          child: DsCalendar.single(
            monthLabel: 'July 2025',
            weekdayLabels: _calendarWeekdays,
            days: _julyDays(),
            onDaySelected: (date) => picked = date,
          ),
        ),
      ),
    );

    // The leading 30 June cell is disabled.
    await tester.tap(find.text('30').first);
    expect(picked, isNull);
  });

  testWidgets('DsCalendar paints selected, today and disabled from tokens', (tester) async {
    late DsColors colors;
    late DsBrandColors brand;

    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: 360,
          child: Builder(
            builder: (context) {
              colors = context.ds.color;
              brand = context.ds.brand;
              return DsCalendar.single(
                monthLabel: 'July 2025',
                weekdayLabels: _calendarWeekdays,
                days: _julyDays(),
                today: DateTime(2025, 7, 16),
                selectedDate: DateTime(2025, 7, 18),
              );
            },
          ),
        ),
      ),
    );

    expect(_pillOf(tester, '18').color, brand.brandBackgroundPrimary);
    expect(_pillOf(tester, '16').color, brand.brandBackgroundSecondary);
    expect(_pillOf(tester, '17').color, colors.globalBackgroundElevated);
    // Disabled cells carry no fill of their own.
    expect(_pillOf(tester, '30').color, isNull);

    expect(tester.widget<Text>(find.text('18')).style!.color, colors.globalForegroundOnAccent);
    expect(tester.widget<Text>(find.text('16')).style!.color, brand.brandForegroundSecondary);
    expect(
      tester.widget<Text>(find.text('30').first).style!.color,
      colors.globalForegroundDisabled,
    );
  });

  testWidgets('DsCalendar gives today the headline ramp and other days callout', (tester) async {
    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: 360,
          child: DsCalendar.single(
            monthLabel: 'July 2025',
            weekdayLabels: _calendarWeekdays,
            days: _julyDays(),
            today: DateTime(2025, 7, 16),
          ),
        ),
      ),
    );

    expect(tester.widget<Text>(find.text('16')).style!.fontSize, 17);
    expect(tester.widget<Text>(find.text('17')).style!.fontSize, 16);
  });

  testWidgets('DsCalendar draws one dot per indicator in the system colours', (tester) async {
    late DsColors colors;
    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: 360,
          child: Builder(
            builder: (context) {
              colors = context.ds.color;
              return DsCalendar.single(
                monthLabel: 'July 2025',
                weekdayLabels: _calendarWeekdays,
                days: [
                  DsCalendarDay(
                    date: DateTime(2025, 7, 1),
                    indicators: const [DsCalendarIndicator.positive, DsCalendarIndicator.negative],
                  ),
                  DsCalendarDay(
                    date: DateTime(2025, 7, 2),
                    indicators: const [DsCalendarIndicator.negative],
                  ),
                  for (var d = 3; d <= 7; d++) DsCalendarDay(date: DateTime(2025, 7, d)),
                ],
              );
            },
          ),
        ),
      ),
    );

    expect(_circles(colors.systemPositiveBackgroundPrimary), findsOneWidget);
    expect(_circles(colors.systemNegativeBackgroundPrimary), findsNWidgets(2));
  });

  testWidgets('DsCalendar renders caller legend copy', (tester) async {
    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: 360,
          child: DsCalendar.single(
            monthLabel: 'July 2025',
            weekdayLabels: _calendarWeekdays,
            days: _julyDays(),
            legend: const [
              DsCalendarLegendEntry(DsCalendarIndicator.positive, 'Boʻsh'),
              DsCalendarLegendEntry(DsCalendarIndicator.negative, 'Band'),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Boʻsh'), findsOneWidget);
    expect(find.text('Band'), findsOneWidget);
  });

  testWidgets('DsCalendar without a month label hides the header', (tester) async {
    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: 360,
          child: DsCalendar.single(
            weekdayLabels: _calendarWeekdays,
            days: _julyDays(),
            onPreviousMonth: () {},
            onNextMonth: () {},
          ),
        ),
      ),
    );

    expect(find.byType(Icon), findsNothing);
  });

  testWidgets('DsCalendar month navigation fires both ways', (tester) async {
    var back = 0;
    var forward = 0;
    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: 360,
          child: DsCalendar.single(
            monthLabel: 'July 2025',
            weekdayLabels: _calendarWeekdays,
            days: _julyDays(),
            onPreviousMonth: () => back++,
            onNextMonth: () => forward++,
          ),
        ),
      ),
    );

    await tester.tap(find.byType(Icon).first);
    await tester.tap(find.byType(Icon).last);
    expect(back, 1);
    expect(forward, 1);
  });

  testWidgets('DsCalendar.range bands the days between the endpoints', (tester) async {
    late DsBrandColors brand;
    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: 360,
          child: Builder(
            builder: (context) {
              brand = context.ds.brand;
              return DsCalendar.range(
                monthLabel: 'July 2025',
                weekdayLabels: _calendarWeekdays,
                days: _julyDays(),
                rangeStart: DateTime(2025, 7, 8),
                rangeEnd: DateTime(2025, 7, 11),
              );
            },
          ),
        ),
      ),
    );

    // Both endpoints take the Selected pill.
    expect(_pillOf(tester, '8').color, brand.brandBackgroundPrimary);
    expect(_pillOf(tester, '11').color, brand.brandBackgroundPrimary);
    // The two days between keep the band visible instead of a flat fill.
    expect(_pillOf(tester, '9').color, isNull);
    expect(_pillOf(tester, '10').color, isNull);
    expect(tester.widget<Text>(find.text('9')).style!.color, brand.brandForegroundSecondary);
    // Outside the range, ordinary styling.
    expect(_pillOf(tester, '12').color, isNot(brand.brandBackgroundPrimary));

    // The band is drawn as two halves per day so a run reads continuous:
    // one half at each endpoint, two for each day between.
    final band = _bandBoxes(brand.brandBackgroundSecondary);
    expect(band, findsNWidgets(6));
    for (final element in band.evaluate()) {
      final size = (element.renderObject! as RenderBox).size;
      expect(size.height, greaterThan(0), reason: 'band collapsed to zero height');
      expect(size.width, greaterThan(0));
    }
  });

  testWidgets('DsCalendar.range with one endpoint draws no band', (tester) async {
    late DsBrandColors brand;
    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: 360,
          child: Builder(
            builder: (context) {
              brand = context.ds.brand;
              return DsCalendar.range(
                monthLabel: 'July 2025',
                weekdayLabels: _calendarWeekdays,
                days: _julyDays(),
                rangeStart: DateTime(2025, 7, 8),
              );
            },
          ),
        ),
      ),
    );

    expect(_pillOf(tester, '8').color, brand.brandBackgroundPrimary);
    expect(_bandBoxes(brand.brandBackgroundSecondary), findsNothing);
  });

  test('DsCalendar rejects a malformed grid', () {
    expect(
      () => DsCalendar.single(weekdayLabels: const ['Mo'], days: _julyDays()),
      throwsA(isA<AssertionError>()),
    );
    expect(
      () => DsCalendar.single(
        weekdayLabels: _calendarWeekdays,
        days: [DsCalendarDay(date: DateTime(2025, 7, 1))],
      ),
      throwsA(isA<AssertionError>()),
    );
  });

  testWidgets('a negative large badge tints its icon lighter than its label', (tester) async {
    await tester.pumpWidget(
      wrap(const DsBadge.large('Oops', type: DsBadgeType.negative, icon: PhosphorIconsFill.info)),
    );
    final c = DsColors.light;
    expect(tester.widget<Icon>(find.byType(Icon)).color, c.systemNegativeBackgroundSecondary);
    expect(tester.widget<Text>(find.text('Oops')).style!.color, c.globalForegroundOnAccent);

    await tester.pumpWidget(
      wrap(const DsBadge.large('Ok', type: DsBadgeType.positive, icon: PhosphorIconsFill.info)),
    );
    expect(
      tester.widget<Icon>(find.byType(Icon)).color,
      tester.widget<Text>(find.text('Ok')).style!.color,
    );
  });

  testWidgets('a subtle brand badge takes the brand secondary pair', (tester) async {
    late DsBrandColors brand;
    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) {
            brand = context.ds.brand;
            return const DsBadge.large(
              'Soon',
              type: DsBadgeType.brand,
              state: DsBadgeState.secondary,
              icon: PhosphorIconsFill.clock,
            );
          },
        ),
      ),
    );
    final box = tester.widget<Container>(
      find.descendant(of: find.byType(DsBadge), matching: find.byType(Container)),
    );
    expect((box.decoration! as ShapeDecoration).color, brand.brandBackgroundSecondary);
    expect(tester.widget<Text>(find.text('Soon')).style!.color, brand.brandForegroundSecondary);
    expect(tester.widget<Icon>(find.byType(Icon)).color, brand.brandForegroundSecondary);
  });

  testWidgets('strong brand badges fill with the brand and keep their labels readable', (
    tester,
  ) async {
    late DsBrandColors brand;
    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) {
            brand = context.ds.brand;
            return const Column(
              children: [
                DsBadge.large('Large', type: DsBadgeType.brand),
                DsBadge.text('Text', type: DsBadgeType.brand),
                DsBadge.text('Subtle', type: DsBadgeType.brand, state: DsBadgeState.secondary),
              ],
            );
          },
        ),
      ),
    );
    Color? fill(String label) =>
        (tester
                    .widget<Container>(
                      find.ancestor(of: find.text(label), matching: find.byType(Container)),
                    )
                    .decoration!
                as ShapeDecoration)
            .color;
    Color? ink(String label) => tester.widget<Text>(find.text(label)).style!.color;

    expect(fill('Large'), brand.brandBackgroundPrimary);
    expect(ink('Large'), brand.brandBackgroundSecondary);
    expect(fill('Text'), brand.brandBackgroundPrimary);
    expect(ink('Text'), DsColors.light.globalForegroundOnAccent);
    expect(fill('Subtle'), brand.brandBackgroundSecondary);
    expect(ink('Subtle'), brand.brandForegroundPrimary);
  });
}

// ---------------------------------------------------------------- DsCalendar

const _calendarWeekdays = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];

/// July 2025 starting Monday, padded to 35 cells.
List<DsCalendarDay> _julyDays() => [
  DsCalendarDay(date: DateTime(2025, 6, 30), isDisabled: true),
  for (var d = 1; d <= 31; d++) DsCalendarDay(date: DateTime(2025, 7, d)),
  for (var d = 1; d <= 3; d++) DsCalendarDay(date: DateTime(2025, 8, d), isDisabled: true),
];

Finder _bandBoxes(Color color) =>
    find.byWidgetPredicate((w) => w is ColoredBox && w.color == color);

Finder _circles(Color color) => find.byWidgetPredicate(
  (w) =>
      w is DecoratedBox &&
      w.decoration is BoxDecoration &&
      (w.decoration as BoxDecoration).color == color &&
      (w.decoration as BoxDecoration).shape == BoxShape.circle,
);

ShapeDecoration _pillOf(WidgetTester tester, String day) =>
    tester
            .widget<Container>(
              find.ancestor(of: find.text(day), matching: find.byType(Container)).first,
            )
            .decoration!
        as ShapeDecoration;
