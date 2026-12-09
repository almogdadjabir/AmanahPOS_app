import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/features/inventory/data/local/expiry_report_store.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/expiry_report_cubit.dart';
import 'package:amana_pos/features/inventory/presentation/widgets/expiry_chart.dart'
    show compactNumber;
import 'package:amana_pos/features/inventory/presentation/widgets/expiry_widgets.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_format.dart';
import 'package:amana_pos/features/reports_share/report_share_doc.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:intl/intl.dart' show DateFormat;

/// The Expiry report as the shared page. Costs only when [showCost] (owner,
/// manager); a cashier's copy has units and days.
ReportShareDoc buildExpiryShareDoc({
  required AppLocalizations tr,
  required String locale,
  required bool isRtl,
  required String businessName,
  required ExpiryReportCubit cubit,
  required bool showCost,
  required String currency,
  required String Function(ProductData) nameOf,
  required DateTime now,
}) {
  final h = cubit.headline;
  final chart = cubit.chart;
  String qty(double v) => formatQty(v);
  final none = h.weekBatches == 0 && h.expiredBatches == 0;
  final sub = none
      ? tr.xrNothingWeek
      : [
          if (h.weekBatches > 0)
            tr.xrBatchesUnits('${h.weekBatches}', qty(h.weekUnits)),
          if (h.expiredBatches > 0)
            tr.xrExpiredSummary('${h.expiredBatches}', qty(h.expiredUnits)),
        ].join(' ');

  ShareChart? shareChart;
  if (chart != null && chart.buckets.isNotEmpty) {
    final range = chart.range;
    final values = [for (final b in chart.buckets) showCost ? b.cost : b.units];
    final weekBars = (7 / range.bucketDays).ceil();
    // The shared page is drawn off-screen in the light palette.
    final red = DsColors.light.systemNegativeForegroundPrimary;
    final amber = DsColors.light.systemWarningForegroundPrimary;
    final teal = DsBrandColors
        .table[DsBrand.amana]![DsThemeMode.light]!
        .brandBackgroundPrimary;
    final n = values.length;
    shareChart = ShareChart(
      values: values,
      maxLabel: compactNumber(values.fold<double>(0, (a, b) => b > a ? b : a)),
      axisLabels: {
        0: tr.xrEarlier,
        range.todayBucket: tr.xrToday,
        n - 1: tr.xrPlusDays('${range.days}'),
      },
      barColors: [
        for (var i = 0; i < n; i++)
          i < range.todayBucket
              ? red
              : i < range.todayBucket + weekBars
              ? amber
              : teal,
      ],
      legend: [tr.xrLegendExpired, tr.xrLegendWeek, tr.xrLegendLater],
      legendColors: [red, amber, teal],
    );
  }

  final tips = <String>[];
  for (final t in cubit.tips) {
    if (t.kind == ExpiryTipKind.removeExpired) {
      tips.add('${tr.xrTipRemove('${t.batches}')} ${tr.xrTipRemoveBody}');
    } else {
      final f = t.forecast!;
      final name = nameOf(f.batch.product);
      tips.add(
        '${tr.xrTipWont(name)} ${f.noSales ? tr.xrTipWontNoSales(qty(f.qty), '${f.daysLeft}') : tr.xrTipWontBody(qty(f.qty), '${f.daysLeft}', qty((f.perDay * 10).round() / 10))}',
      );
    }
  }

  double v(ExpiryCategoryRow r) => showCost ? r.cost : r.units;
  final cats = cubit.categories;
  final maxCat = cats.isEmpty
      ? 0.0
      : cats.map(v).reduce((a, b) => a > b ? a : b);

  return ReportShareDoc(
    businessName: businessName,
    title: tr.xrTitle,
    rangeLabel: DateFormat.yMMMEd(locale).format(now),
    updatedText: tr.rpUpdated(DateFormat('HH:mm', 'en_US').format(now)),
    isRtl: isRtl,
    fileSlug: 'expiry_report',
    headlineLabel: tr.xrHeadlineWeek,
    headlineValue: showCost ? expiryMoney(h.weekCost) : qty(h.weekUnits),
    headlineUnit: showCost ? '$currency · ${tr.xrAtCost}' : tr.xrUnitsWord,
    subLine: sub,
    chart: shareChart,
    insights: tips,
    sections: [
      if (cats.isNotEmpty)
        ShareSection(
          title: tr.xrByCategory,
          rows: [
            for (final r in cats)
              ShareRow(
                label: (r.name == null || r.name!.trim().isEmpty)
                    ? tr.xrNoCategory
                    : r.name!,
                value: compactNumber(v(r)),
                fraction: maxCat <= 0 ? null : v(r) / maxCat,
              ),
          ],
        ),
    ],
  );
}
