import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/reports_share/widgets/report_widgets.dart';
import 'package:amana_pos/features/reports_share/widgets/scrub_bar_chart.dart';
import 'package:amana_pos/features/sales_history/data/models/sales_report_dto.dart';
import 'package:amana_pos/features/sales_history/domain/report_analysis.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_state.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/report_text.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:amana_pos/theme/app_spacing.dart';
import 'package:amana_pos/theme/app_theme_colors.dart';
import 'package:amana_pos/widgets/app_amount.dart';
import 'package:flutter/material.dart';

/// Chart colours from the app theme.
BarChartColors reportBarColors(BuildContext context) {
  final c = context.appColors;
  return BarChartColors(
    bar: c.primary,
    ink: c.textPrimary,
    muted: c.textHint,
    grid: c.border,
    axis: c.borderStrong,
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
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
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
            Text(
              label,
              style: text.bodyMedium!.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: 2),
            AppAmount(
              value: valueText(value, money: money),
              unit: unit,
              textAlign: TextAlign.start,
              unitColor: colors.textHint,
              style: text.displayMedium!.copyWith(
                fontSize: 36,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: AppDims.s2,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (pill != null) ...[
                  DeltaPill(text: pill.text, up: pill.up),
                  Text(
                    versusLabel(tr, widget.preset),
                    style: text.bodySmall!.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
                Text(
                  sub,
                  style: text.bodySmall!.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: AppDims.s3),
            if (series.values.isNotEmpty)
              ReportCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                    const SizedBox(height: AppDims.s2),
                    Wrap(
                      spacing: AppDims.s3,
                      runSpacing: 4,
                      children: [
                        ReportLegendItem(
                          color: colors.primary,
                          label: tr.rpLegendThis,
                        ),
                        if (marks != null)
                          ReportLegendItem(
                            color: colors.textPrimary.withValues(alpha: 0.6),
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
