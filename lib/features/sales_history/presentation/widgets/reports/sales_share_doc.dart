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
  final delta = deltaPercent(
    cur,
    compared == null ? null : headlineValue(compared, money: money),
  );
  String? deltaText;
  bool? up;
  if (delta != null) {
    final p = deltaPill(delta);
    up = p.up;
    final sign = p.up == null ? '' : (p.up! ? '+' : '−');
    final versus = versusLabel(
      tr,
      state.preset,
      offset: state.offset,
      byTime: soFar == null
          ? null
          : DateFormat.j(
              locale,
            ).format(state.updatedAt ?? now ?? DateTime.now()),
    );
    deltaText = '$sign${p.text} $versus';
  }
  final insights = insightLines(
    tr,
    locale,
    computeInsights(r, prev, money: money),
    money: money,
    currency: unit,
  );

  // Payments as one stacked bar.
  final pays = [...r.paymentMethods]
    ..sort(
      (a, b) => (money ? b.amount : b.count.toDouble()).compareTo(
        money ? a.amount : a.count.toDouble(),
      ),
    );
  final payTotal = pays.fold<double>(
    0,
    (a, p) => a + (money ? p.amount : p.count.toDouble()),
  );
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
        ? (r.summary.salesCount == 1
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
                  valueText: money ? saleNumber(p.amount) : '${p.count}',
                  fraction: (money ? p.amount : p.count.toDouble()) / payTotal,
                ),
            ],
          ),
    sections: [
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
