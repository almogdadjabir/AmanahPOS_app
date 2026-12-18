import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/reports_share/widgets/report_widgets.dart';
import 'package:amana_pos/features/reports_share/widgets/scrub_bar_chart.dart';
import 'package:amana_pos/features/sales_history/data/models/sales_report_dto.dart';
import 'package:amana_pos/features/sales_history/domain/report_analysis.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/report_payment_sheet.dart';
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
    this.onReturns,
  });

  final SalesReport report;
  final bool money;

  /// Opens the list of the period's returns.
  final VoidCallback? onReturns;

  /// Gets the tapped method; the screen explains it before opening sales.
  final ValueChanged<PaymentMethodBreakdown>? onMethod;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final c = ds.color;
    // The bar shares what sales put on each method BEFORE refunds, so every
    // part is positive and the denominator is a real total. Refunds are shown
    // beside it, never hidden inside a 0% slice.
    double v(PaymentMethodBreakdown p) =>
        money ? p.received : p.count.toDouble();
    final all = [...report.paymentMethods]
      ..sort((a, b) => v(b).compareTo(v(a)));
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
          valueText: money
              ? signedMoney(context, all[i].received)
              : '${all[i].count}',
          percentText: v(all[i]) > 0
              ? '${(fraction(v(all[i])) * 100).round()}%'
              : '0%',
          fraction: fraction(v(all[i])),
          color: palette[i % palette.length],
          onTap: onMethod == null ? null : () => onMethod!(all[i]),
        ),
    ];
    final withRefunds = money ? all.where((p) => p.refunded > 0).toList() : [];
    final unit = reportUnit(tr, report.currency);
    final net = summary.netSalesAmount;
    return Padding(
      padding: EdgeInsets.only(top: ds.space.sm),
      child: ReportCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (money) ...[
              ReportCardTitle(tr.rpMoney),
              _SumRow(
                tr.rpSalesLine,
                signedMoney(context, summary.grossSalesAmount),
              ),
              if (summary.refundAmount != 0)
                DsPressable(
                  onPressed: onReturns,
                  child: Row(
                    spacing: ds.space.xs,
                    children: [
                      Expanded(
                        child: _SumRow(
                          tr.rpReturnsLine,
                          signedMoney(context, -summary.refundAmount),
                        ),
                      ),
                      if (onReturns != null)
                        DsIcon(
                          PhosphorIconsRegular.caretRight,
                          size: 14,
                          color: ds.color.globalForegroundDisabled,
                          mirrorInRtl: true,
                        ),
                    ],
                  ),
                ),
              const DsDivider(),
              _SumRow(
                tr.rpNetLine,
                '${signedMoney(context, net)} $unit',
                strong: true,
              ),
              if (net < 0)
                Padding(
                  padding: EdgeInsets.only(top: ds.space.xs2),
                  child: DsText.footnote(
                    tr.rpNegativeExplain('${saleNumber(-net)} $unit'),
                    color: c.systemNegativeForegroundPrimary,
                  ),
                ),
              if (summary.totalTaxCollected > 0)
                DsText.footnote(
                  tr.rpTaxIncluded(saleNumber(summary.totalTaxCollected)),
                  color: c.globalForegroundSecondary,
                ),
              if (segs.isNotEmpty) DsGap.v(ds.space.md),
            ],
            if (segs.isNotEmpty) ...[
              ReportCardTitle(
                money ? tr.rpHowPaid : tr.rpWhereSales,
                sub: money ? tr.rpPayShareNote : null,
              ),
              StackedBar(segments: segs),
            ],
            if (withRefunds.isNotEmpty) ...[
              DsGap.v(ds.space.sm),
              for (final p in withRefunds) _MethodNetRow(method: p, unit: unit),
            ],
            if (money && all.any((p) => p.method == 'credit'))
              Padding(
                padding: EdgeInsets.only(top: ds.space.xs),
                child: DsText.footnote(
                  tr.rpOnAccountNote,
                  color: c.globalForegroundSecondary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// "Cash: received 1,079.13, refunded 5,280, net −4,200.87" for a method that
/// had refunds, so a negative net is never a bare number.
class _MethodNetRow extends StatelessWidget {
  const _MethodNetRow({required this.method, required this.unit});

  final PaymentMethodBreakdown method;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final negative = method.amount < 0;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: ds.space.xs2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: ds.space.xs,
            children: [
              DsText.callout(salePaymentName(context, method.method)),
              DsText.callout(
                '${signedMoney(context, method.amount)} $unit',
                color: negative
                    ? ds.color.systemNegativeForegroundPrimary
                    : null,
              ),
            ],
          ),
          DsText.footnote(
            '${tr.rpReceived} ${signedMoney(context, method.received)} · '
            '${tr.rpRefundedLine} ${signedMoney(context, method.refunded)}',
            color: ds.color.globalForegroundSecondary,
          ),
        ],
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
      // Wraps to a second line instead of overflowing when the amount is big
      // or the text is large; one line otherwise.
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: ds.space.xs,
        children: [
          strong ? DsText.headline(label) : DsText.callout(label),
          strong ? DsText.headline(value) : DsText.callout(value),
        ],
      ),
    );
  }
}

/// What actually came in (paid sales after returns, plus customer repayments),
/// apart from credit given. A repayment is not a sale and a write-off is not
/// cash: they sit on their own lines.
class SalesCollectionsCard extends StatelessWidget {
  const SalesCollectionsCard({
    super.key,
    required this.report,
    required this.money,
    this.onDebts,
  });

  final SalesReport report;
  final bool money;
  final VoidCallback? onDebts;

  @override
  Widget build(BuildContext context) {
    final c = report.collections;
    if (!money || c == null) return const SizedBox.shrink();
    final credit = report.paymentMethods
        .where((p) => p.method == 'credit')
        .fold<double>(0, (a, p) => a + p.received);
    // Net of returns, everything but credit.
    final paidForSales = report.paymentMethods
        .where((p) => p.method != 'credit')
        .fold<double>(0, (a, p) => a + p.amount);
    final nothing =
        paidForSales == 0 &&
        credit == 0 &&
        c.repayments == 0 &&
        c.writeOffs == 0 &&
        c.owedNow == 0;
    if (nothing) return const SizedBox.shrink();
    final tr = context.tr;
    final ds = context.ds;
    final unit = reportUnit(tr, report.currency);
    return Padding(
      padding: EdgeInsets.only(top: ds.space.sm),
      child: ReportCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ReportCardTitle(tr.rpCollectTitle, sub: tr.rpCollectSub),
            _SumRow(tr.rpCollectSales, signedMoney(context, paidForSales)),
            _SumRow(
              c.repaymentCount > 0
                  ? '${tr.rpCollectRepay} (${tr.rpCollectRepayCount(c.repaymentCount)})'
                  : tr.rpCollectRepay,
              signedMoney(context, c.repayments),
            ),
            const DsDivider(),
            _SumRow(
              tr.rpCollectTotal,
              '${signedMoney(context, paidForSales + c.repayments)} $unit',
              strong: true,
            ),
            DsGap.v(ds.space.sm),
            if (credit != 0)
              _SumRow(tr.rpCollectCredit, signedMoney(context, credit)),
            if (c.writeOffs != 0)
              _SumRow(tr.rpCollectWriteOff, signedMoney(context, c.writeOffs)),
            DsPressable(
              onPressed: onDebts,
              child: Row(
                spacing: ds.space.xs,
                children: [
                  Expanded(
                    child: _SumRow(
                      tr.rpCollectOwed,
                      '${signedMoney(context, c.owedNow)} $unit',
                    ),
                  ),
                  if (onDebts != null)
                    DsIcon(
                      PhosphorIconsRegular.caretRight,
                      size: 14,
                      color: ds.color.globalForegroundDisabled,
                      mirrorInRtl: true,
                    ),
                ],
              ),
            ),
            DsText.footnote(
              tr.rpCollectOwedNote,
              color: ds.color.globalForegroundSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

/// Stock that needs a look now. Quiet when there is nothing to report.
class SalesStockWatchCard extends StatelessWidget {
  const SalesStockWatchCard({super.key, required this.report});

  final SalesReport report;

  @override
  Widget build(BuildContext context) {
    final w = report.stockWatch;
    if (w == null || (w.needsAttention == 0 && w.negative == 0)) {
      return const SizedBox.shrink();
    }
    final tr = context.tr;
    final ds = context.ds;
    return Padding(
      padding: EdgeInsets.only(top: ds.space.sm),
      child: ReportCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ReportCardTitle(tr.rpStockTitle, sub: tr.rpStockNow),
            if (w.needsAttention > 0)
              DsText.callout(
                w.outOfStock > 0
                    ? '${tr.rpStockNeeds(w.needsAttention)} · ${tr.rpStockOut(w.outOfStock)}'
                    : tr.rpStockNeeds(w.needsAttention),
              ),
            if (w.negative > 0) DsText.callout(tr.rpStockNegative(w.negative)),
          ],
        ),
      ),
    );
  }
}

/// Gross profit, only where costs were stored, with how much of the period
/// that covers. Owners and managers only (the same gate as cost).
class SalesProfitCard extends StatelessWidget {
  const SalesProfitCard({super.key, required this.report, required this.money});

  final SalesReport report;
  final bool money;

  @override
  Widget build(BuildContext context) {
    final p = report.profit;
    if (!money || p == null) return const SizedBox.shrink();
    final tr = context.tr;
    final ds = context.ds;
    final unit = reportUnit(tr, report.currency);
    final margin = p.margin;
    final partial = p.coverage < 0.995;
    return Padding(
      padding: EdgeInsets.only(top: ds.space.sm),
      child: ReportCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ReportCardTitle(tr.rpProfitTitle, sub: tr.rpProfitSub),
            _SumRow(tr.rpProfitSalesLine, signedMoney(context, p.costedSales)),
            _SumRow(tr.rpCostOfGoods, signedMoney(context, -p.costOfGoods)),
            const DsDivider(),
            _SumRow(
              tr.rpProfitTitle,
              '${signedMoney(context, p.grossProfit)} $unit',
              strong: true,
            ),
            if (margin != null)
              _SumRow(
                tr.rpMarginLine,
                dsFigure(context, '${(margin * 100).toStringAsFixed(1)}%'),
              ),
            if (partial)
              Padding(
                padding: EdgeInsets.only(top: ds.space.xs2),
                child: DsText.footnote(
                  tr.rpProfitCoverage('${(p.coverage * 100).floor()}'),
                  color: ds.color.globalForegroundSecondary,
                ),
              ),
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
                sub: money && c.profit != null && c.profitCoverage != null
                    ? tr.rpCategoryProfit(
                        signedMoney(context, c.profit!),
                        (c.profitCoverage! * 100).round(),
                      )
                    : null,
                fraction: maxV <= 0 ? 0 : v(c) / maxV,
              ),
            DsGap.v(context.ds.space.xs),
            DsText.footnote(
              tr.rpCategoryPolicy,
              color: context.ds.color.globalForegroundSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

/// The products customers gave back most in the period.
class SalesReturnedCard extends StatelessWidget {
  const SalesReturnedCard({
    super.key,
    required this.report,
    required this.money,
    this.onProduct,
  });

  final SalesReport report;
  final bool money;
  final ValueChanged<String>? onProduct;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final rows = report.returnedProducts;
    if (rows.isEmpty) return const SizedBox.shrink();
    final maxV = rows.first.quantity;
    return Padding(
      padding: EdgeInsets.only(top: context.ds.space.sm),
      child: ReportCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ReportCardTitle(tr.rpReturnedTitle, sub: tr.rpReturnedSub),
            for (final r in rows)
              HBarRow(
                label: r.name.isEmpty ? tr.rpReturnedUnknown : r.name,
                valueText: saleQty(r.quantity),
                sub: money ? tr.rpReturnedValue(saleNumber(r.amount)) : null,
                fraction: maxV <= 0 ? 0 : r.quantity / maxV,
                onTap: onProduct == null || r.name.isEmpty
                    ? null
                    : () => onProduct!(r.productId),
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
