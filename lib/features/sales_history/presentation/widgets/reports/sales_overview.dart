import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/reports_share/widgets/report_widgets.dart';
import 'package:amana_pos/features/reports_share/widgets/scrub_bar_chart.dart';
import 'package:amana_pos/features/sales_history/data/models/sales_report_dto.dart';
import 'package:amana_pos/features/sales_history/domain/report_analysis.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_state.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/report_text.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:flutter/widgets.dart';

/// Chart colours from the design system.
BarChartColors reportBarColors(BuildContext context) {
  final ds = context.ds;
  return BarChartColors(
    bar: ds.brand.brandBackgroundPrimary,
    ink: ds.color.globalForegroundPrimary,
    muted: ds.color.globalForegroundTertiary,
    grid: ds.color.globalBackgroundMuted,
    axis: ds.color.globalForegroundDisabled,
    labelStyle: ds.text.caption2,
  );
}

/// The top of Reports: one sentence, one big number, how it compares with the
/// previous period, and the bars. Touching the bars changes the sentence and
/// the number to the bar under the finger (the scrub index lives in a
/// notifier, so only this part repaints while sliding).
class SalesOverview extends StatefulWidget {
  const SalesOverview({
    super.key,
    required this.report,
    required this.previous,
    required this.preset,
    required this.money,
  });

  final SalesReport report;
  final SalesReport? previous;
  final ReportPreset preset;
  final bool money;

  @override
  State<SalesOverview> createState() => _SalesOverviewState();
}

class _SalesOverviewState extends State<SalesOverview> {
  final ValueNotifier<int?> _scrub = ValueNotifier<int?>(null);

  @override
  void dispose() {
    _scrub.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final r = widget.report;
    final money = widget.money;
    final series = trendSeries(r.trend, money: money);
    final marks = previousMarks(r, widget.previous, money: money);
    var peak = -1;
    for (var i = 0; i < series.values.length; i++) {
      if (series.values[i] > 0 &&
          (peak < 0 || series.values[i] > series.values[peak])) {
        peak = i;
      }
    }
    final maxV = [
      ...series.values,
      ...?marks,
    ].fold<double>(0, (a, b) => b > a ? b : a);
    final total = headlineValue(r, money: money);
    final delta = deltaPercent(
      total,
      widget.previous == null
          ? null
          : headlineValue(widget.previous!, money: money),
    );
    final unit = money
        ? (r.currency.isEmpty ? tr.shUnit : r.currency)
        : tr.rpSalesWord;
    final axis = trendAxisLabels(series, locale);
    final colorsBar = reportBarColors(context);

    return ValueListenableBuilder<int?>(
      valueListenable: _scrub,
      builder: (context, sel, _) {
        final scrubbing = sel != null && sel < series.values.length;
        final label = scrubbing
            ? scrubTitle(series, sel, locale)
            : headlineLabel(tr, widget.preset, money);
        final value = scrubbing ? series.values[sel] : total;
        final String sub;
        if (scrubbing) {
          sub = tr.rpSalesOnly(series.counts[sel]);
        } else if (money) {
          sub = tr.rpFromSales(
            saleNumber(r.summary.salesCount),
            saleNumber(r.summary.averageSaleAmount),
          );
        } else {
          sub = tr.rpSalesOnly(r.summary.salesCount);
        }
        final pill = (!scrubbing && delta != null) ? deltaPill(delta) : null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DsText.callout(label, color: ds.color.globalForegroundSecondary),
            DsAmount(
              value: valueText(value, money: money),
              unit: unit,
              size: DsAmountSize.largeTitle,
              align: DsAmountAlign.start,
              unitColor: ds.color.globalForegroundTertiary,
            ),
            DsGap.v(ds.space.xs),
            Wrap(
              spacing: ds.space.xs,
              runSpacing: ds.space.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (pill != null) ...[
                  DeltaPill(text: pill.text, up: pill.up),
                  DsText.footnote(
                    versusLabel(tr, widget.preset),
                    color: ds.color.globalForegroundSecondary,
                  ),
                ],
                DsText.footnote(sub, color: ds.color.globalForegroundSecondary),
              ],
            ),
            DsGap.v(ds.space.sm),
            if (series.values.isNotEmpty)
              ReportCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: ds.space.xs,
                  children: [
                    ScrubBarChart(
                      values: series.values,
                      marks: marks,
                      highlight: peak < 0 || scrubbing ? null : peak,
                      scrub: scrubbing ? sel : null,
                      onScrub: (i) => _scrub.value = i,
                      axisLabels: axis,
                      maxLabel: axisValue(maxV),
                      colors: colorsBar,
                      semanticsLabel: tr.rpChartSemantics(
                        '${valueText(value, money: money)} $unit, $label',
                      ),
                    ),
                    Wrap(
                      spacing: ds.space.sm,
                      runSpacing: ds.space.xs2,
                      children: [
                        ReportLegendItem(
                          color: ds.brand.brandBackgroundPrimary,
                          label: tr.rpLegendThis,
                        ),
                        if (marks != null)
                          ReportLegendItem(
                            color: ds.color.globalForegroundSecondary,
                            label: tr.rpLegendLast,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
