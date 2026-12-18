import 'package:amana_pos/utilities/currency_label.dart';
import 'package:amana_design_system/amana_design_system.dart'
    show PhosphorIconsRegular;
import 'package:amana_pos/features/inventory/presentation/widgets/expiry_chart.dart'
    show compactNumber;
import 'package:amana_pos/features/reports_share/widgets/report_widgets.dart';
import 'package:amana_pos/features/sales_history/data/models/sales_report_dto.dart';
import 'package:amana_pos/features/sales_history/domain/report_analysis.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_state.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:intl/intl.dart' show DateFormat;

/// Words of the Reports screen and its share page, kept apart from the
/// widgets so the screen and the picture say the same thing.

String hourLabel(String locale, int hour) =>
    DateFormat.j(locale).format(DateTime(2000, 1, 1, hour % 24));

/// The unit written after money: the translated pound unless the business
/// uses another currency.
String reportUnit(AppLocalizations tr, String currency) =>
    currencyLabel(tr, currency);

/// The dates on screen: "Today, Thu, Dec 10", "Dec 5 – Dec 11",
/// "December 2026".
String periodDates(
  AppLocalizations tr,
  String locale,
  ReportPreset preset,
  int offset,
  DateTime? from,
  DateTime? to,
) {
  if (from == null || to == null) return '';
  if (preset == ReportPreset.thisMonth) {
    return DateFormat.yMMMM(locale).format(from);
  }
  if (from == to) {
    final day = DateFormat.MMMEd(locale).format(from);
    if (preset == ReportPreset.today && offset == 0) {
      return tr.rpTodayDate(day);
    }
    if (preset == ReportPreset.today && offset == 1) {
      return tr.rpYesterdayDate(day);
    }
    return day;
  }
  final md = DateFormat.MMMd(locale);
  return '${md.format(from)} – ${md.format(to)}';
}

/// "today", "this week"... as it reads inside "Net sales today".
String periodWord(AppLocalizations tr, ReportPreset p) => switch (p) {
  ReportPreset.today => tr.rpPeriodToday,
  ReportPreset.yesterday => tr.rpPeriodYesterday,
  ReportPreset.thisWeek => tr.rpPeriodWeek,
  ReportPreset.thisMonth => tr.rpPeriodMonth,
  ReportPreset.custom => tr.rpPeriodRange,
};

/// "Net sales this week" (owner) or "Sales this week" (cashier).
/// An older period has its dates above it, so it is just "Net sales".
String headlineLabel(
  AppLocalizations tr,
  ReportPreset p,
  bool money, {
  int offset = 0,
}) {
  if (offset > 0 && !(p == ReportPreset.today && offset == 1)) {
    return money ? tr.rpNetSales : tr.rpNetSalesCount;
  }
  final word = periodWord(
    tr,
    p == ReportPreset.today && offset == 1 ? ReportPreset.yesterday : p,
  );
  return money ? tr.rpHeadNet(word) : tr.rpHeadCount(word);
}

/// "vs last week".
/// [byTime] is set for today, which is compared with yesterday up to now.
String versusLabel(
  AppLocalizations tr,
  ReportPreset p, {
  int offset = 0,
  String? byTime,
}) => switch (p) {
  ReportPreset.today when offset > 0 => tr.rpVsDayBefore,
  ReportPreset.today when byTime != null => tr.rpVsYesterdayBy(byTime),
  ReportPreset.today => tr.rpVsYesterday,
  ReportPreset.yesterday => tr.rpVsDayBefore,
  ReportPreset.thisWeek when offset > 0 => tr.rpVsWeekBefore,
  ReportPreset.thisWeek when byTime != null => tr.rpVsLastWeekSoFar,
  ReportPreset.thisWeek => tr.rpVsLastWeek,
  ReportPreset.thisMonth when offset > 0 => tr.rpVsMonthBefore,
  ReportPreset.thisMonth when byTime != null => tr.rpVsLastMonthSoFar,
  ReportPreset.thisMonth => tr.rpVsLastMonth,
  ReportPreset.custom => tr.rpVsPrevious,
};

/// The change pill: text ("14%") and direction (null = flat).
({String text, bool? up}) deltaPill(double pct) {
  final r = pct.round();
  return (text: '${r.abs()}%', up: r == 0 ? null : r > 0);
}

String valueText(double v, {required bool money}) =>
    money ? saleNumber(v) : v.round().toString();

String axisValue(double v) => compactNumber(v);

/// Bar index to its label under the axis.
Map<int, String> trendAxisLabels(TrendSeries s, String locale) {
  if (s.hourly) {
    return {
      for (final h in [0, 6, 12, 18, 23]) h: hourLabel(locale, h),
    };
  }
  final n = s.days.length;
  String f(DateFormat d, int i) {
    final day = s.days[i];
    return day == null ? '' : d.format(day);
  }

  if (n == 0) return const {};
  if (n <= 7) {
    final e = DateFormat.E(locale);
    return {for (var i = 0; i < n; i++) i: f(e, i)};
  }
  final md = DateFormat.MMMd(locale);
  return {0: f(md, 0), (n - 1) ~/ 2: f(md, (n - 1) ~/ 2), n - 1: f(md, n - 1)};
}

/// What is under the finger: "Fri, Nov 27" or "6 PM - 7 PM".
String scrubTitle(TrendSeries s, int i, String locale) {
  if (s.hourly) {
    return '${hourLabel(locale, i)} – ${hourLabel(locale, i + 1)}';
  }
  final d = i < s.days.length ? s.days[i] : null;
  return d == null ? '' : DateFormat.MMMEd(locale).format(d);
}

/// "Nov 23 – Nov 29, 2026" (one day: "Sun, Nov 29, 2026").
String rangeText(SalesReport r, String locale) {
  final from = DateTime.tryParse(r.rangeFrom);
  final to = DateTime.tryParse(r.rangeTo);
  if (from == null || to == null) return '';
  if (from == to) return DateFormat.yMMMEd(locale).format(from);
  return '${DateFormat.MMMd(locale).format(from)} – ${DateFormat.yMMMd(locale).format(to)}';
}

/// The "What stood out" sentences, as bold start + rest.
List<InsightLine> insightLines(
  AppLocalizations tr,
  String locale,
  List<Insight> items, {
  required bool money,
  required String currency,
}) {
  final out = <InsightLine>[];
  for (final i in items) {
    switch (i.kind) {
      case InsightKind.bestDay:
        final day = DateFormat.EEEE(locale).format(i.day!);
        out.add(
          InsightLine(
            icon: PhosphorIconsRegular.star,
            bold: tr.rpInsBestDayLead(day),
            text: tr.rpInsBestDayRest('${i.pct}'),
          ),
        );
      case InsightKind.refunds:
        final lead = switch (i.refundTrend!) {
          RefundTrend.up => tr.rpInsRefundsUp('${i.pct}'),
          RefundTrend.down => tr.rpInsRefundsDown('${i.pct}'),
          RefundTrend.appeared => tr.rpInsRefundsNew,
        };
        final rest = money
            ? tr.rpInsRefundsMoney(
                '${saleNumber(i.amount)} $currency',
                '${i.count}',
              )
            : tr.rpInsRefundsCount('${i.count}');
        out.add(
          InsightLine(
            icon: PhosphorIconsRegular.arrowUUpLeft,
            mirrorIcon: true,
            bold: lead,
            text: rest,
            warn: i.refundTrend != RefundTrend.down,
          ),
        );
      case InsightKind.peakWindow:
        out.add(
          InsightLine(
            icon: PhosphorIconsRegular.clock,
            bold: tr.rpInsPeakLead(
              hourLabel(locale, i.hour),
              hourLabel(locale, i.hour + 2),
            ),
            text: tr.rpInsPeakRest('${i.pct}'),
          ),
        );
    }
  }
  return out;
}
