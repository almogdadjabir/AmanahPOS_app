import 'package:amana_pos/features/reports_share/report_share_doc.dart';
import 'package:amana_pos/features/reports_share/report_share_page.dart';
import 'package:amana_pos/features/sales_history/data/models/sales_report_dto.dart';
import 'package:amana_pos/features/sales_history/domain/report_analysis.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_state.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/report_text.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:intl/intl.dart' show DateFormat;

/// Sales report -> the page that is shared as picture and PDF. A cashier's
/// copy ([money] false) has counts and quantities only: no amounts at all.
ReportShareDoc buildSalesShareDoc({
  required SalesReportState state,
  required AppLocalizations tr,
  required String locale,
  required bool money,
  required bool isRtl,
  required String businessName,
  DateTime? now,
}) {
  final r = state.report!;
  final prev = state.previous;
  final unit = reportUnit(tr, r.currency);
  final series = trendSeries(r.trend, money: money);
  final marks = previousMarks(r, prev, money: money);
  var peak = -1;
  for (var i = 0; i < series.values.length; i++) {
    if (series.values[i] > 0 &&
        (peak < 0 || series.values[i] > series.values[peak])) {
      peak = i;
    }
  }
  final cur = headlineValue(r, money: money);
  final soFar = state.previousSoFar;
  final compared = soFar ?? prev;
  final comparedTotal = compared == null
      ? null
      : headlineValue(compared, money: money);
  final delta = deltaPercent(cur, comparedTotal);
  final diff = delta == null ? absoluteChange(cur, comparedTotal) : null;
  String? deltaText;
  bool? up;
  final versus = versusLabel(
    tr,
    state.preset,
    offset: state.offset,
    byTime: soFar == null
        ? null
        : DateFormat.j(locale).format(state.updatedAt ?? now ?? DateTime.now()),
  );
  if (delta != null) {
    final p = deltaPill(delta);
    up = p.up;
    final sign = p.up == null ? '' : (p.up! ? '+' : '−');
    deltaText = '$sign${p.text} $versus';
  } else if (diff != null) {
    // No sensible percentage: the same wording as the screen, in money.
    final amount = money
        ? '${saleNumber(diff.abs())} $unit'
        : '${diff.abs().round()}';
    up = diff > 0;
    deltaText =
        '${diff > 0 ? tr.rpMoreThan(amount) : tr.rpLessThan(amount)} $versus';
  }
  final insights = insightLines(
    tr,
    locale,
    computeInsights(r, prev, money: money),
    money: money,
    currency: unit,
  );

  // Payments as one stacked bar of what sales put on each method, before
  // refunds (so every part is positive); refunds follow as their own rows.
  double pay(PaymentMethodBreakdown p) =>
      money ? p.received : p.count.toDouble();
  final pays = [...r.paymentMethods]..sort((a, b) => pay(b).compareTo(pay(a)));
  final payTotal = pays.fold<double>(0, (a, p) => pay(p) > 0 ? a + pay(p) : a);
  final refundedRows = money ? pays.where((p) => p.refunded > 0).toList() : [];
  String money2(double v) => '${v < 0 ? '−' : ''}${saleNumber(v.abs())}';
  // Product bars: value for the owner, quantity for a cashier.
  final prods = sortProducts(
    r.topProducts,
    money ? ProductSort.byValue : ProductSort.byQuantity,
  ).take(5).toList();
  double pv(SalesTopProduct p) => money ? p.grossAmount : p.quantitySold;
  final maxProd = prods.isEmpty ? 0.0 : pv(prods.first);

  final stamp = DateFormat(
    'HH:mm',
    'en_US',
  ).format(state.updatedAt ?? now ?? DateTime.now());
  return ReportShareDoc(
    businessName: businessName,
    title: tr.rpTitle,
    rangeLabel: rangeText(r, locale),
    updatedText: state.offline
        ? tr.rpUpdatedOffline(stamp)
        : tr.rpUpdated(stamp),
    isRtl: isRtl,
    fileSlug: 'sales_report',
    headlineLabel: headlineLabel(tr, state.preset, money, offset: state.offset),
    headlineValue: valueText(cur, money: money),
    headlineUnit: money ? unit : tr.rpSalesWord,
    deltaText: deltaText,
    deltaUp: up,
    subLine: money
        ? (r.summary.netSalesAmount < 0
                  ? '${tr.rpNegativeExplain('${saleNumber(-r.summary.netSalesAmount)} $unit')}  '
                  : '') +
              (r.summary.salesCount == 1
                  ? tr.rpFromOneSale(saleNumber(r.summary.averageSaleAmount))
                  : tr.rpFromSales(
                      saleNumber(r.summary.salesCount),
                      saleNumber(r.summary.averageSaleAmount),
                    ))
        : null,
    chart: series.values.isEmpty
        ? null
        : ShareChart(
            values: series.values,
            marks: marks,
            highlight: peak < 0 ? null : peak,
            axisLabels: trendAxisLabels(series, locale),
            maxLabel: axisValue(
              [
                ...series.values,
                ...?marks,
              ].fold<double>(0, (a, b) => b > a ? b : a),
            ),
            minLabel:
                [
                      ...series.values,
                      ...?marks,
                    ].fold<double>(0, (a, b) => b < a ? b : a) <
                    0
                ? '−${axisValue(-[...series.values, ...?marks].fold<double>(0, (a, b) => b < a ? b : a))}'
                : '',
            legend: [tr.rpLegendThis, if (marks != null) tr.rpLegendLast],
            legendColors: [
              ReportSharePage.brand,
              if (marks != null) ReportSharePage.grey,
            ],
          ),
    insights: [for (final i in insights) '${i.bold}${i.text}'],
    stacked: payTotal <= 0
        ? null
        : ShareStacked(
            title: money ? tr.rpHowPaid : tr.rpWhereSales,
            segments: [
              for (final p in pays)
                ShareSegment(
                  label: salePaymentLabel(tr, p.method),
                  valueText: money ? money2(p.received) : '${p.count}',
                  fraction: pay(p) <= 0 ? 0 : pay(p) / payTotal,
                ),
            ],
          ),
    sections: [
      if (refundedRows.isNotEmpty)
        ShareSection(
          title: tr.rpRefundedLine,
          rows: [
            for (final p in refundedRows)
              ShareRow(
                label: salePaymentLabel(tr, p.method),
                value:
                    '${money2(p.amount)} · ${tr.rpRefundedLine} ${money2(-p.refunded)}',
              ),
          ],
        ),
      if (prods.isNotEmpty)
        ShareSection(
          title: tr.rpBestSellers,
          rows: [
            for (final p in prods)
              ShareRow(
                label: p.name,
                value: money
                    ? saleNumber(p.grossAmount)
                    : tr.rpSold(saleQty(p.quantitySold)),
                fraction: maxProd <= 0 ? null : pv(p) / maxProd,
              ),
          ],
        ),
    ],
  );
}
