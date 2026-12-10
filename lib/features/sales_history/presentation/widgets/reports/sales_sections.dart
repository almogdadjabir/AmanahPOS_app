import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/reports_share/widgets/report_widgets.dart';
import 'package:amana_pos/features/reports_share/widgets/scrub_bar_chart.dart';
import 'package:amana_pos/features/sales_history/data/models/sales_report_dto.dart';
import 'package:amana_pos/features/sales_history/domain/report_analysis.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/report_text.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/sales_overview.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:flutter/widgets.dart';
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
      currency: reportUnit(tr, report.currency),
    );
    if (lines.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(top: context.ds.space.sm),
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

/// Sales, returns and what is left, then how customers paid: one stacked bar
/// and a row per method that opens the sales behind it.
class SalesPaymentsCard extends StatelessWidget {
  const SalesPaymentsCard({
    super.key,
    required this.report,
    required this.money,
    this.onMethod,
  });

  final SalesReport report;
  final bool money;
  final ValueChanged<String>? onMethod;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final c = ds.color;
    double v(PaymentMethodBreakdown p) => money ? p.amount : p.count.toDouble();
    final all = [...report.paymentMethods]
      ..sort((a, b) => v(b).compareTo(v(a)));
    // A method with more returns than sales is below zero: it is listed, but
    // takes no part of the bar.
    final total = all.fold<double>(0, (a, p) => v(p) > 0 ? a + v(p) : a);
    final summary = report.summary;
    final hasMoney =
        money && (summary.grossSalesAmount != 0 || summary.refundAmount != 0);
    if (all.isEmpty && !hasMoney) return const SizedBox.shrink();
    final palette = [
      ds.brand.brandBackgroundPrimary,
      c.accentOrangeBackgroundPrimary,
      c.systemInfoBackgroundPrimary,
      c.systemPositiveBackgroundPrimary,
      c.systemNegativeBackgroundPrimary,
    ];
    double fraction(double x) => total <= 0 || x <= 0 ? 0 : x / total;
    final segs = <StackSegment>[
      for (var i = 0; i < all.length; i++)
        StackSegment(
          label: salePaymentName(context, all[i].method),
          valueText: money ? saleNumber(all[i].amount) : '${all[i].count}',
          percentText: '${(fraction(v(all[i])) * 100).round()}%',
          fraction: fraction(v(all[i])),
          color: palette[i % palette.length],
          onTap: onMethod == null ? null : () => onMethod!(all[i].method),
        ),
    ];
    final unit = reportUnit(tr, report.currency);
    return Padding(
      padding: EdgeInsets.only(top: ds.space.sm),
      child: ReportCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (money) ...[
              ReportCardTitle(tr.rpMoney),
              _SumRow(tr.rpSalesLine, saleNumber(summary.grossSalesAmount)),
              if (summary.refundAmount != 0)
                _SumRow(
                  tr.rpReturnsLine,
                  '−${saleNumber(summary.refundAmount)}',
                ),
              const DsDivider(),
              _SumRow(
                tr.rpNetLine,
                '${saleNumber(summary.netSalesAmount)} $unit',
                strong: true,
              ),
              if (summary.totalTaxCollected > 0)
                DsText.footnote(
                  tr.rpTaxIncluded(saleNumber(summary.totalTaxCollected)),
                  color: c.globalForegroundSecondary,
                ),
              if (segs.isNotEmpty) DsGap.v(ds.space.md),
            ],
            if (segs.isNotEmpty) ...[
              ReportCardTitle(money ? tr.rpHowPaid : tr.rpWhereSales),
              StackedBar(segments: segs),
            ],
          ],
        ),
      ),
    );
  }
}

class _SumRow extends StatelessWidget {
  const _SumRow(this.label, this.value, {this.strong = false});

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: ds.space.xs2),
      child: Row(
        spacing: ds.space.xs,
        children: [
          Expanded(
            child: strong ? DsText.headline(label) : DsText.callout(label),
          ),
          Directionality(
            textDirection: TextDirection.ltr,
            child: strong ? DsText.headline(value) : DsText.callout(value),
          ),
        ],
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
    this.onProduct,
  });

  final SalesReport report;
  final bool money;
  final VoidCallback onSeeAll;
  final ValueChanged<String>? onProduct;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    if (report.topProducts.isEmpty) return const SizedBox.shrink();
    final rows = sortProducts(
      report.topProducts,
      money ? ProductSort.byValue : ProductSort.byQuantity,
    ).take(5).toList();
    double v(SalesTopProduct p) => money ? p.grossAmount : p.quantitySold;
    final maxV = v(rows.first);
    return Padding(
      padding: EdgeInsets.only(top: context.ds.space.sm),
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
                onTap: onProduct == null ? null : () => onProduct!(p.productId),
              ),
            DsGap.v(ds.space.xs),
            DsPressable(
              onPressed: onSeeAll,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: ds.space.xs),
                child: Row(
                  children: [
                    Expanded(
                      child: DsText.subheadline(
                        tr.rpSeeAllCount('${report.topProducts.length}'),
                        color: ds.brand.brandForegroundPrimary,
                      ),
                    ),
                    DsIcon(
                      PhosphorIconsRegular.caretRight,
                      size: 16,
                      color: ds.brand.brandForegroundPrimary,
                      mirrorInRtl: true,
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
      padding: EdgeInsets.only(top: context.ds.space.sm),
      child: ReportCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ReportCardTitle(tr.rpTopCategories),
            for (final c in top)
              HBarRow(
                label: c.categoryId.isEmpty ? tr.rpUncategorized : c.name,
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
      padding: EdgeInsets.only(top: context.ds.space.sm),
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
              height: context.ds.space(120),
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
      padding: EdgeInsets.only(top: context.ds.space.sm),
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
              height: context.ds.space(110),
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
