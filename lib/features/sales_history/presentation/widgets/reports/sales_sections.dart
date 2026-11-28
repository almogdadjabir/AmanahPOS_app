import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/reports_share/widgets/report_widgets.dart';
import 'package:amana_pos/features/reports_share/widgets/scrub_bar_chart.dart';
import 'package:amana_pos/features/sales_history/data/models/sales_report_dto.dart';
import 'package:amana_pos/features/sales_history/domain/report_analysis.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/report_text.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/sales_overview.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:amana_pos/theme/app_spacing.dart';
import 'package:amana_pos/theme/app_theme_colors.dart';
import 'package:amana_pos/theme/phosphor_icons.dart';
import 'package:amana_pos/widgets/directional_icon.dart';
import 'package:amana_pos/widgets/pressable.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

/// "What stood out": two or three sentences worked out on the phone.
class SalesInsightsCard extends StatelessWidget {
  const SalesInsightsCard({
    super.key,
    required this.report,
    required this.previous,
    required this.money,
  });

  final SalesReport report;
  final SalesReport? previous;
  final bool money;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final lines = insightLines(
      tr,
      locale,
      computeInsights(report, previous, money: money),
      money: money,
      currency: report.currency.isEmpty ? tr.shUnit : report.currency,
    );
    if (lines.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppDims.s3),
      child: ReportCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ReportCardTitle(tr.rpStoodOut),
            InsightList(lines: lines),
          ],
        ),
      ),
    );
  }
}

/// How it was paid: ONE stacked bar and a legend (replaces the donut).
class SalesPaymentsCard extends StatelessWidget {
  const SalesPaymentsCard({
    super.key,
    required this.report,
    required this.money,
  });

  final SalesReport report;
  final bool money;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final c = context.appColors;
    double v(PaymentMethodBreakdown p) => money ? p.amount : p.count.toDouble();
    final all = [...report.paymentMethods]
      ..sort((a, b) => v(b).compareTo(v(a)));
    final total = all.fold<double>(0, (a, p) => a + v(p));
    if (total <= 0) return const SizedBox.shrink();
    final palette = [c.primary, c.warning, c.info, c.success, c.danger];
    final shown = all.length > 5 ? all.take(4).toList() : all;
    final rest = all.length > 5
        ? all.skip(4).toList()
        : const <PaymentMethodBreakdown>[];
    final restSum = rest.fold<double>(0, (a, p) => a + v(p));
    String share(double x) => '${(x / total * 100).round()}%';
    final segs = <StackSegment>[
      for (var i = 0; i < shown.length; i++)
        StackSegment(
          label: salePaymentName(context, shown[i].method),
          valueText: money ? axisValue(shown[i].amount) : '${shown[i].count}',
          percentText: share(v(shown[i])),
          fraction: v(shown[i]) / total,
          color: palette[i % palette.length],
        ),
      if (rest.isNotEmpty)
        StackSegment(
          label: tr.xrOther,
          valueText: money
              ? axisValue(restSum)
              : '${rest.fold<int>(0, (a, p) => a + p.count)}',
          percentText: share(restSum),
          fraction: restSum / total,
          color: c.textHint,
        ),
    ];
    final unit = report.currency.isEmpty ? tr.shUnit : report.currency;
    return Padding(
      padding: const EdgeInsets.only(top: AppDims.s3),
      child: ReportCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ReportCardTitle(
              money ? tr.rpWhereMoney : tr.rpWhereSales,
              sub: money
                  ? tr.rpPaySub(
                      '$unit ${axisValue(report.summary.netSalesAmount)}',
                      '$unit ${axisValue(report.summary.grossSalesAmount)}',
                    )
                  : null,
            ),
            StackedBar(segments: segs),
          ],
        ),
      ),
    );
  }
}

/// The five best sellers as bars, and the way into the full list.
class SalesBestSellersCard extends StatelessWidget {
  const SalesBestSellersCard({
    super.key,
    required this.report,
    required this.money,
    required this.onSeeAll,
  });

  final SalesReport report;
  final bool money;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final colors = context.appColors;
    if (report.topProducts.isEmpty) return const SizedBox.shrink();
    final rows = sortProducts(
      report.topProducts,
      money ? ProductSort.byValue : ProductSort.byQuantity,
    ).take(5).toList();
    double v(SalesTopProduct p) => money ? p.grossAmount : p.quantitySold;
    final maxV = v(rows.first);
    return Padding(
      padding: const EdgeInsets.only(top: AppDims.s3),
      child: ReportCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ReportCardTitle(
              tr.rpBestSellers,
              sub: money ? tr.rpBySales : tr.rpByQty,
            ),
            for (final p in rows)
              HBarRow(
                label: p.name,
                valueText: money
                    ? saleNumber(p.grossAmount)
                    : saleQty(p.quantitySold),
                sub: money ? tr.rpSold(saleQty(p.quantitySold)) : null,
                fraction: maxV <= 0 ? 0 : v(p) / maxV,
              ),
            const SizedBox(height: AppDims.s2),
            Pressable(
              onTap: onSeeAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppDims.s2),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr.rpSeeAllProducts,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: colors.primary,
                        ),
                      ),
                    ),
                    DirectionalIcon(
                      icon: PhosphorIconsRegular.caretRight,
                      size: 16,
                      color: colors.primary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SalesCategoriesCard extends StatelessWidget {
  const SalesCategoriesCard({
    super.key,
    required this.report,
    required this.money,
  });

  final SalesReport report;
  final bool money;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    if (report.topCategories.isEmpty) return const SizedBox.shrink();
    double v(SalesTopCategory c) => money ? c.grossAmount : c.quantitySold;
    final rows = [...report.topCategories]
      ..sort((a, b) => v(b).compareTo(v(a)));
    final top = rows.take(5).toList();
    final maxV = v(top.first);
    return Padding(
      padding: const EdgeInsets.only(top: AppDims.s3),
      child: ReportCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ReportCardTitle(tr.rpTopCategories),
            for (final c in top)
              HBarRow(
                label: c.name,
                valueText: money
                    ? saleNumber(c.grossAmount)
                    : saleQty(c.quantitySold),
                fraction: maxV <= 0 ? 0 : v(c) / maxV,
              ),
          ],
        ),
      ),
    );
  }
}

/// Busiest hours (24 bars, the peak in full colour).
class SalesPeakHoursCard extends StatelessWidget {
  const SalesPeakHoursCard({
    super.key,
    required this.report,
    required this.money,
  });

  final SalesReport report;
  final bool money;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final values = List<double>.filled(24, 0);
    for (final h in report.peakHours) {
      if (h.hour >= 0 && h.hour < 24) {
        values[h.hour] += money ? h.amount : h.salesCount.toDouble();
      }
    }
    final p = peakHour(report, money: money);
    if (p == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppDims.s3),
      child: ReportCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ReportCardTitle(
              tr.rpPeakHours,
              sub: tr.rpPeakSub(
                hourLabel(locale, p.hour),
                hourLabel(locale, p.hour + 1),
                '${(p.share * 100).round()}',
              ),
            ),
            ScrubBarChart(
              values: values,
              highlight: p.hour,
              height: 120,
              axisLabels: {
                for (final h in [0, 6, 12, 18, 23]) h: hourLabel(locale, h),
              },
              maxLabel: axisValue(
                values.fold<double>(0, (a, b) => b > a ? b : a),
              ),
              colors: reportBarColors(context),
              semanticsLabel: tr.rpPeakHours,
            ),
          ],
        ),
      ),
    );
  }
}

/// Busiest weekdays (only for ranges of a week or more).
class SalesDayOfWeekCard extends StatelessWidget {
  const SalesDayOfWeekCard({
    super.key,
    required this.report,
    required this.money,
  });

  final SalesReport report;
  final bool money;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final locale = Localizations.localeOf(context).toLanguageTag();
    // 2024-01-01 is a Monday (ISO weekday 1).
    DateTime dayOf(int weekday) => DateTime(2024, 1, weekday);
    final values = List<double>.filled(7, 0);
    for (final d in report.dayOfWeek) {
      if (d.weekday >= 1 && d.weekday <= 7) {
        values[d.weekday - 1] += money ? d.amount : d.salesCount.toDouble();
      }
    }
    var peak = 0;
    for (var i = 1; i < 7; i++) {
      if (values[i] > values[peak]) peak = i;
    }
    if (values[peak] <= 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppDims.s3),
      child: ReportCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ReportCardTitle(
              tr.rpBusiestDays,
              sub: tr.rpBusiestDaySub(
                DateFormat.EEEE(locale).format(dayOf(peak + 1)),
              ),
            ),
            ScrubBarChart(
              values: values,
              highlight: peak,
              height: 110,
              axisLabels: {
                for (var i = 0; i < 7; i++)
                  i: DateFormat.E(locale).format(dayOf(i + 1)),
              },
              maxLabel: axisValue(values[peak]),
              colors: reportBarColors(context),
              semanticsLabel: tr.rpBusiestDays,
            ),
          ],
        ),
      ),
    );
  }
}
