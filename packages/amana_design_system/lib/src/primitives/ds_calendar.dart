import 'package:flutter/material.dart' show MaterialLocalizations;
import 'ds_plain_icon.dart';
import 'package:flutter/widgets.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../generated/ds_primitives.g.dart';
import '../theme/ds_context.dart';
import '../theme/ds_layers.dart';
import 'ds_scope.dart';
import '../theme/ds_effects.dart';
import 'ds_gap.dart';
import 'ds_pressable.dart';
import 'ds_text.dart';

enum _Type { single, range }

enum _DayState { normal, selected, today, disabled }

enum _Band { none, start, middle, end }

enum DsCalendarIndicator { positive, negative }

@immutable
class DsCalendarDay {
  const DsCalendarDay({
    required this.date,
    this.indicators = const <DsCalendarIndicator>[],
    this.isDisabled = false,
    this.semanticLabel,
  });

  final DateTime date;
  final List<DsCalendarIndicator> indicators;
  final bool isDisabled;

  final String? semanticLabel;
}

@immutable
class DsCalendarLegendEntry {
  const DsCalendarLegendEntry(this.indicator, this.label);

  final DsCalendarIndicator indicator;
  final String label;
}

class DsCalendar extends StatelessWidget {
  const DsCalendar._({
    required _Type type,
    required this.weekdayLabels,
    required this.days,
    this.monthLabel,
    this.selectedDate,
    this.rangeStart,
    this.rangeEnd,
    this.today,
    this.legend = const <DsCalendarLegendEntry>[],
    this.onDaySelected,
    this.onPreviousMonth,
    this.onNextMonth,
    this.previousMonthLabel,
    this.nextMonthLabel,
    super.key,
  }) : _type = type,
       assert(weekdayLabels.length == _columns, 'weekdayLabels needs exactly $_columns entries'),
       assert(days.length % _columns == 0, 'days must be padded to whole weeks');

  const DsCalendar.single({
    required List<String> weekdayLabels,
    required List<DsCalendarDay> days,
    String? monthLabel,
    DateTime? selectedDate,
    DateTime? today,
    List<DsCalendarLegendEntry> legend = const <DsCalendarLegendEntry>[],
    ValueChanged<DateTime>? onDaySelected,
    VoidCallback? onPreviousMonth,
    VoidCallback? onNextMonth,
    String? previousMonthLabel,
    String? nextMonthLabel,
    Key? key,
  }) : this._(
         type: _Type.single,
         weekdayLabels: weekdayLabels,
         days: days,
         monthLabel: monthLabel,
         selectedDate: selectedDate,
         today: today,
         legend: legend,
         onDaySelected: onDaySelected,
         onPreviousMonth: onPreviousMonth,
         onNextMonth: onNextMonth,
         previousMonthLabel: previousMonthLabel,
         nextMonthLabel: nextMonthLabel,
         key: key,
       );

  const DsCalendar.range({
    required List<String> weekdayLabels,
    required List<DsCalendarDay> days,
    String? monthLabel,
    DateTime? rangeStart,
    DateTime? rangeEnd,
    DateTime? today,
    List<DsCalendarLegendEntry> legend = const <DsCalendarLegendEntry>[],
    ValueChanged<DateTime>? onDaySelected,
    VoidCallback? onPreviousMonth,
    VoidCallback? onNextMonth,
    String? previousMonthLabel,
    String? nextMonthLabel,
    Key? key,
  }) : this._(
         type: _Type.range,
         weekdayLabels: weekdayLabels,
         days: days,
         monthLabel: monthLabel,
         rangeStart: rangeStart,
         rangeEnd: rangeEnd,
         today: today,
         legend: legend,
         onDaySelected: onDaySelected,
         onPreviousMonth: onPreviousMonth,
         onNextMonth: onNextMonth,
         previousMonthLabel: previousMonthLabel,
         nextMonthLabel: nextMonthLabel,
         key: key,
       );

  final String? monthLabel;
  final List<String> weekdayLabels;
  final List<DsCalendarDay> days;
  final DateTime? selectedDate;
  final DateTime? rangeStart;
  final DateTime? rangeEnd;
  final DateTime? today;
  final List<DsCalendarLegendEntry> legend;
  final ValueChanged<DateTime>? onDaySelected;
  final VoidCallback? onPreviousMonth;
  final VoidCallback? onNextMonth;
  final String? previousMonthLabel;
  final String? nextMonthLabel;
  final _Type _type;

  static const int _columns = 7;
  static const double _navSize = 44;
  static const double _iconSize = 24;
  static const double _weekdayHeight = 32;
  static const double _gutter = DsSpace.xs2;

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static bool _laterDay(DateTime a, DateTime b) =>
      DateTime(a.year, a.month, a.day).isAfter(DateTime(b.year, b.month, b.day));

  _DayState _stateFor(DsCalendarDay day) {
    if (day.isDisabled) return _DayState.disabled;
    final selected = switch (_type) {
      _Type.single => selectedDate != null && _sameDay(day.date, selectedDate!),
      _Type.range =>
        (rangeStart != null && _sameDay(day.date, rangeStart!)) ||
            (rangeEnd != null && _sameDay(day.date, rangeEnd!)),
    };
    if (selected) return _DayState.selected;
    if (today != null && _sameDay(day.date, today!)) return _DayState.today;
    return _DayState.normal;
  }

  _Band _bandFor(DsCalendarDay day) {
    if (_type != _Type.range) return _Band.none;
    final start = rangeStart;
    final end = rangeEnd;
    if (start == null || end == null || _sameDay(start, end)) return _Band.none;
    if (_sameDay(day.date, start)) return _Band.start;
    if (_sameDay(day.date, end)) return _Band.end;
    if (_laterDay(day.date, start) && _laterDay(end, day.date)) return _Band.middle;
    return _Band.none;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ds.color;
    final flat = DsSheetScope.of(context);

    return Semantics(
      container: true,
      child: Container(
        // In a sheet the sheet is already the card and pads once.
        padding: flat ? EdgeInsets.zero : EdgeInsets.all(context.ds.space.md),
        foregroundDecoration: flat
            ? null
            : ShapeDecoration(
                shape: DsShape.adaptive(
                  borderRadius: BorderRadius.circular(context.ds.radius.xl3),
                  side: BorderSide(color: c.strokeHcOnlyDefault, width: DsLayers.hairline(context)),
                ),
              ),
        decoration: flat
            ? null
            : ShapeDecoration(
                color: c.globalBackgroundElevated,
                shadows: DsEffects.shadowDefault(c.shadowDefault),
                shape: DsShape.adaptive(borderRadius: BorderRadius.circular(context.ds.radius.xl3)),
              ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (monthLabel != null) ...[_header(context), DsGap.v(context.ds.space.xs)],
            ExcludeSemantics(child: _weekdays(context)),
            DsGap.v(context.ds.space.xs),
            ..._weeks(context),
            if (legend.isNotEmpty) ...[DsGap.v(context.ds.space.xs), _legend(context)],
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return _headerRow(context, rtl);
  }

  Widget _headerRow(BuildContext context, bool rtl) => Row(
    children: [
      _navButton(
        context,
        rtl ? PhosphorIconsBold.caretRight : PhosphorIconsBold.caretLeft,
        onPreviousMonth,
        previousMonthLabel,
      ),
      Expanded(
        child: Semantics(
          header: true,
          headingLevel: 2,
          liveRegion: true,
          child: DsText.headline(
            monthLabel!,
            align: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
      _navButton(
        context,
        rtl ? PhosphorIconsBold.caretLeft : PhosphorIconsBold.caretRight,
        onNextMonth,
        nextMonthLabel,
      ),
    ],
  );

  Widget _navButton(
    BuildContext context,
    IconData icon,
    VoidCallback? onPressed,
    String? semanticLabel,
  ) {
    final navSize = context.ds.space(_navSize);
    if (onPressed == null) return SizedBox(width: navSize, height: navSize);
    final c = context.ds.color;

    return Semantics(
      button: true,
      enabled: true,
      label: semanticLabel,
      child: DsPressable(
        onPressed: onPressed,
        child: Container(
          width: navSize,
          height: navSize,
          alignment: Alignment.center,
          foregroundDecoration: ShapeDecoration(
            shape: StadiumBorder(
              side: BorderSide(color: c.strokeHcOnlyDefault, width: DsLayers.hairline(context)),
            ),
          ),
          decoration: ShapeDecoration(color: c.globalBackgroundMuted, shape: StadiumBorder()),
          child: DsPlainIcon(
            icon,
            size: context.ds.space(_iconSize),
            color: c.globalForegroundPrimary,
          ),
        ),
      ),
    );
  }

  Widget _weekdays(BuildContext context) {
    final c = context.ds.color;
    return SizedBox(
      height: context.ds.space(_weekdayHeight),
      child: Row(
        children: [
          for (final label in weekdayLabels)
            Expanded(
              child: Center(
                child: DsText.footnote(
                  label,
                  color: c.globalForegroundTertiary,
                  align: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _weeks(BuildContext context) {
    final rows = <Widget>[];
    for (var start = 0; start < days.length; start += _columns) {
      if (rows.isNotEmpty) rows.add(DsGap.v(context.ds.space.xs));
      rows.add(_week(start));
    }
    return rows;
  }

  Widget _week(int start) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var column = 0; column < _columns; column++)
          Expanded(child: _cell(start + column, column)),
      ],
    ),
  );

  Widget _cell(int index, int column) {
    final day = days[index];
    final state = _stateFor(day);
    final tappable = state != _DayState.disabled && onDaySelected != null;

    return _DsCalendarCell(
      day: day,
      state: state,
      band: _bandFor(day),
      // Half a gutter each inner edge: the band bleeds, the pills stay 4pt apart.
      leadingInset: column == 0 ? 0 : _gutter / 2,
      trailingInset: column == _columns - 1 ? 0 : _gutter / 2,
      onPressed: tappable ? () => onDaySelected!(day.date) : null,
    );
  }

  Widget _legend(BuildContext context) {
    final c = context.ds.color;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: context.ds.space.md,
      runSpacing: context.ds.space.xs2,
      children: [
        for (final entry in legend)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Dot(size: _Dot.legend, color: _indicatorColor(context, entry.indicator)),
              const DsGap.h(_Dot.legendGap),
              // Only the label flexes; caller-supplied copy runs long in Russian.
              Flexible(
                child: DsText.footnote(
                  entry.label,
                  color: c.globalForegroundSecondary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

Color _indicatorColor(BuildContext context, DsCalendarIndicator indicator) {
  final c = context.ds.color;
  return switch (indicator) {
    DsCalendarIndicator.positive => c.systemPositiveBackgroundPrimary,
    DsCalendarIndicator.negative => c.systemNegativeBackgroundPrimary,
  };
}

class _DsCalendarCell extends StatelessWidget {
  const _DsCalendarCell({
    required this.day,
    required this.state,
    required this.band,
    required this.leadingInset,
    required this.trailingInset,
    required this.onPressed,
  });

  final DsCalendarDay day;
  final _DayState state;
  final _Band band;
  final double leadingInset;
  final double trailingInset;
  final VoidCallback? onPressed;

  static const double _minHeight = 44;
  static const double _contentGap = 2;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.color;
    final b = ds.brand;

    final (Color? pill, Color foreground, bool hcBorder) = switch (state) {
      _DayState.normal => (c.globalBackgroundElevated, c.globalForegroundPrimary, true),
      _DayState.today => (b.brandBackgroundSecondary, b.brandForegroundSecondary, true),
      _DayState.selected => (b.brandBackgroundPrimary, c.globalForegroundOnAccent, false),
      _DayState.disabled => (null, c.globalForegroundDisabled, false),
    };

    // A banded day keeps the band visible instead of its own flat fill.
    final banded = band == _Band.middle && state == _DayState.normal;
    final fill = banded ? null : pill;
    final label = banded ? b.brandForegroundSecondary : foreground;

    final number = '${day.date.day}';
    final content = Container(
      constraints: const BoxConstraints(minHeight: _minHeight),
      padding: EdgeInsets.symmetric(vertical: context.ds.space.xs2),
      foregroundDecoration: hcBorder && !banded
          ? ShapeDecoration(
              shape: DsShape.adaptive(
                borderRadius: BorderRadius.circular(context.ds.radius.md),
                side: BorderSide(color: c.strokeHcOnlyDefault, width: DsLayers.hairline(context)),
              ),
            )
          : null,
      decoration: ShapeDecoration(
        color: fill,
        shape: DsShape.adaptive(borderRadius: BorderRadius.circular(context.ds.radius.md)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          state == _DayState.today
              ? DsText.headline(number, color: label, align: TextAlign.center, maxLines: 1)
              : DsText.callout(number, color: label, align: TextAlign.center, maxLines: 1),
          if (day.indicators.isNotEmpty) ...[
            const DsGap.v(_contentGap),
            _Indicators(indicators: day.indicators),
          ],
        ],
      ),
    );

    // passthrough, or the pill shrinks to the width of the day number.
    final cell = Stack(
      fit: StackFit.passthrough,
      children: [
        if (band != _Band.none)
          Positioned.fill(
            child: _BandLayer(band: band, color: b.brandBackgroundSecondary),
          ),
        Padding(
          padding: EdgeInsetsDirectional.only(start: leadingInset, end: trailingInset),
          child: content,
        ),
      ],
    );

    return Semantics(
      container: true,
      button: onPressed != null,
      enabled: state != _DayState.disabled,
      selected: state == _DayState.selected || band != _Band.none,
      label:
          day.semanticLabel ??
          Localizations.of<MaterialLocalizations>(
            context,
            MaterialLocalizations,
          )?.formatFullDate(day.date) ??
          number,
      onTap: onPressed,
      excludeSemantics: true,
      child: onPressed == null
          ? cell
          : DsPressable(onPressed: onPressed, excludeFromSemantics: true, child: cell),
    );
  }
}

class _BandLayer extends StatelessWidget {
  const _BandLayer({required this.band, required this.color});

  final _Band band;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final leading = band == _Band.middle || band == _Band.end;
    final trailing = band == _Band.middle || band == _Band.start;
    // stretch, or the halves take their zero intrinsic height and vanish.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: leading ? ColoredBox(color: color) : const SizedBox.shrink()),
        Expanded(child: trailing ? ColoredBox(color: color) : const SizedBox.shrink()),
      ],
    );
  }
}

class _Indicators extends StatelessWidget {
  const _Indicators({required this.indicators});

  final List<DsCalendarIndicator> indicators;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < indicators.length; i++) ...[
        if (i > 0) const DsGap.h(_Dot.indicatorGap),
        _Dot(size: _Dot.indicator, color: _indicatorColor(context, indicators[i])),
      ],
    ],
  );
}

class _Dot extends StatelessWidget {
  const _Dot({required this.size, required this.color});

  static const double indicator = 5;
  static const double indicatorGap = 3;
  static const double legend = 8;
  static const double legendGap = 6;

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: DecoratedBox(
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    ),
  );
}
