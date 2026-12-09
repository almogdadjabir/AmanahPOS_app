import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/responsive/adaptive_sheet.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/material.dart' show DateTimeRange, DateUtils;
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' hide TextDirection;

/// Custom range: From and To rows over a month calendar. Resolves with the
/// chosen range, or null when dismissed.
Future<DateTimeRange?> showReportRangeSheet(
  BuildContext context, {
  DateTimeRange? initial,
}) {
  return showAdaptivePanel<DateTimeRange>(
    context,
    builder: (_) => _RangeSheet(initial: initial),
  );
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

class _RangeSheet extends StatefulWidget {
  final DateTimeRange? initial;
  const _RangeSheet({this.initial});

  @override
  State<_RangeSheet> createState() => _RangeSheetState();
}

class _RangeSheetState extends State<_RangeSheet> {
  late final DateTime _today = getIt<BusinessClock>().today().date;
  late DateTime _from;
  late DateTime _to;
  late DateTime _month;
  bool _editingTo = true;

  @override
  void initState() {
    super.initState();
    _from = _day(
      widget.initial?.start ?? DateTime(_today.year, _today.month, 1),
    );
    _to = _day(widget.initial?.end ?? _today);
    _month = DateTime(_to.year, _to.month);
  }

  void _pick(DateTime d) {
    setState(() {
      if (_editingTo) {
        if (d.isBefore(_from)) {
          _from = d;
        } else {
          _to = d;
        }
      } else {
        _from = d;
        if (_to.isBefore(d)) _to = d;
        _editingTo = true;
      }
    });
  }

  void _shiftMonth(int delta) =>
      setState(() => _month = DateTime(_month.year, _month.month + delta));

  /// Whole weeks (Sunday first) covering [_month]; padding days are disabled.
  List<DsCalendarDay> _days() {
    final first = DateTime(_month.year, _month.month);
    final lead = first.weekday % 7;
    final count = DateUtils.getDaysInMonth(_month.year, _month.month);
    final days = <DsCalendarDay>[
      for (var i = 0; i < lead; i++)
        DsCalendarDay(
          date: first.subtract(Duration(days: lead - i)),
          isDisabled: true,
        ),
      for (var d = 1; d <= count; d++)
        DsCalendarDay(
          date: DateTime(_month.year, _month.month, d),
          isDisabled: DateTime(_month.year, _month.month, d).isAfter(_today),
        ),
    ];
    var next = 1;
    while (days.length % 7 != 0) {
      days.add(
        DsCalendarDay(
          date: DateTime(_month.year, _month.month + 1, next++),
          isDisabled: true,
        ),
      );
    }
    return days;
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final fmt = DateFormat.yMMMd(locale);
    final narrow = DateFormat.EEEEE(locale);

    return Padding(
      padding: EdgeInsets.all(ds.space.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ds.space.sm,
        children: [
          DsText.headline(tr.rpCustomRange, align: TextAlign.center),
          DsList(
            hasBackground: true,
            hasDivider: true,
            spacing: DsSpace.zero,
            children: [
              DsListItem(
                onTap: () => setState(() => _editingTo = false),
                state: _editingTo
                    ? DsListItemState.normal
                    : DsListItemState.selected,
                trailing: DsListTrailing(
                  variant: DsListTrailingVariant.text1Line,
                  text: fmt.format(_from),
                  isBold: !_editingTo,
                ),
                child: DsListText.oneLine(tr.rpFrom),
              ),
              DsListItem(
                onTap: () => setState(() => _editingTo = true),
                state: _editingTo
                    ? DsListItemState.selected
                    : DsListItemState.normal,
                trailing: DsListTrailing(
                  variant: DsListTrailingVariant.text1Line,
                  text: fmt.format(_to),
                  isBold: _editingTo,
                ),
                child: DsListText.oneLine(tr.rpTo),
              ),
            ],
          ),
          Directionality(
            textDirection: TextDirection.ltr,
            child: DsCalendar.range(
              weekdayLabels: [
                for (var i = 0; i < 7; i++)
                  narrow.format(DateTime(2023, 1, 1 + i)),
              ],
              days: _days(),
              monthLabel: DateFormat.yMMMM(locale).format(_month),
              rangeStart: _from,
              rangeEnd: _to,
              today: _today,
              onDaySelected: _pick,
              onPreviousMonth: () => _shiftMonth(-1),
              onNextMonth: () => _shiftMonth(1),
            ),
          ),
          Row(
            spacing: ds.space.sm,
            children: [
              Expanded(
                child: DsButton.neutral(
                  label: tr.cancel,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              Expanded(
                child: DsButton.primary(
                  label: tr.rpApply,
                  onPressed: () => Navigator.of(
                    context,
                  ).pop(DateTimeRange(start: _from, end: _to)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
