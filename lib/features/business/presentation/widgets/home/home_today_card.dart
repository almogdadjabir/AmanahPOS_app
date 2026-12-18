import 'package:amana_pos/utilities/currency_label.dart';
import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/features/business/presentation/widgets/home/home_card.dart';
import 'package:amana_pos/features/business/presentation/widgets/home/home_format.dart';
import 'package:amana_pos/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';

/// Hero: gross sales, hourly bars, then sales / average / refunds.
class HomeTodayCard extends StatelessWidget {
  final DashboardSummary? summary;

  const HomeTodayCard({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final s = summary;
    final today = s?.today;
    final isEmpty =
        s == null || (today!.salesCount == 0 && today.grossSalesAmount == 0);

    return HomeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              ds.space.md,
              ds.space.md,
              ds.space.md,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DsText.subheadline(
                  tr.homeGrossSales,
                  color: ds.color.globalForegroundSecondary,
                ),
                DsGap.v(ds.space.xs2),
                DsAmount(
                  value: homeMoney(today?.netSalesAmount ?? 0),
                  unit: currencyLabel(context.tr, s?.currency),
                  size: DsAmountSize.largeTitle,
                  align: DsAmountAlign.start,
                  singleLine: true,
                  unitColor: ds.color.globalForegroundTertiary,
                  // Zero is real business information: it keeps the primary
                  // text color (the disabled color measured ~1.5:1).
                  color: ds.color.globalForegroundPrimary,
                ),
                if (isEmpty)
                  DsGap.v(ds.space.md)
                else ...[
                  DsGap.v(ds.space.md),
                  HourlyBars(
                    points: s.sparkline.points,
                    firstSaleHour: s.sparkline.firstSaleHour,
                    isToday: today.date == getIt<BusinessClock>().today().iso,
                  ),
                  DsGap.v(ds.space.sm),
                ],
              ],
            ),
          ),
          if (!isEmpty) ...[
            const DsDivider(),
            IntrinsicHeight(
              child: Row(
                children: [
                  _Stat(
                    value: today.salesCount.toString(),
                    label: tr.homeStatSales,
                  ),
                  const _StatDivider(),
                  _Stat(
                    value: homeMoney(today.averageSaleAmount),
                    label: tr.homeStatAverage,
                  ),
                  const _StatDivider(),
                  _Stat(
                    value: today.refundCount.toString(),
                    label: tr.homeStatRefunds,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: ds.space.sm),
      child: SizedBox(
        width: ds.space(1),
        child: ColoredBox(color: ds.color.globalBackgroundMuted),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;

  const _Stat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Expanded(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: ds.space.md,
          vertical: ds.space.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DsAmount(
              value: value,
              size: DsAmountSize.title3,
              align: DsAmountAlign.start,
              singleLine: true,
            ),
            DsGap.v(ds.space.xs2),
            DsText.caption1(label, color: ds.color.globalForegroundTertiary),
          ],
        ),
      ),
    );
  }
}

/// Hourly bars. Leading empty hours are trimmed (at least 8 bars stay),
/// the peak hour is tinted and the current hour is solid.
class HourlyBars extends StatelessWidget {
  static const double height = 78;

  final List<SparklinePoint> points;
  final bool isToday;
  final String? firstSaleHour;

  const HourlyBars({
    super.key,
    required this.points,
    required this.isToday,
    this.firstSaleHour,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final barsHeight = ds.space(height);

    if (points.isEmpty) {
      return SizedBox(
        height: barsHeight,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: const DsDivider(),
        ),
      );
    }

    var start = firstSaleHour == null
        ? -1
        : points.indexWhere((p) => p.label == firstSaleHour);
    if (start < 0) start = points.indexWhere((p) => p.amount > 0);
    if (start < 0) start = 0;
    if (points.length - start < 8) start = (points.length - 8).clamp(0, start);
    final shown = points.sublist(start);

    final maxV = shown.map((p) => p.amount).reduce((a, b) => a > b ? a : b);
    final minV = shown.map((p) => p.amount).reduce((a, b) => a < b ? a : b);
    // A refund hour can be below zero: those bars hang under a zero line.
    final signed = minV < 0;
    final peak = maxV > 0 ? shown.indexWhere((p) => p.amount == maxV) : -1;
    final nowIndex = isToday ? shown.length - 1 : -1;

    final base = ds.brand.brandBackgroundSecondary;
    final peakColor = Color.lerp(base, ds.brand.brandBackgroundPrimary, 0.38)!;

    final hours = [for (final p in shown) _hour(p.label)];
    final ticks = shown.length >= 4
        ? [
            for (var i = 0; i < 4; i++)
              hours[((shown.length - 1) * i / 3).round()],
          ]
        : [hours.first, hours.last];

    final tr = context.tr;
    return Semantics(
      container: true,
      label: peak < 0 ? null : tr.homeChartSemantics(shown[peak].label),
      child: ExcludeSemantics(
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            children: [
              if (signed)
                _SignedHourBars(
                  values: [for (final p in shown) p.amount],
                  height: barsHeight,
                  peak: peak,
                  nowIndex: nowIndex,
                  base: base,
                  peakColor: peakColor,
                )
              else
                SizedBox(
                  height: barsHeight,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: ds.space.xs2,
                    children: [
                      for (var i = 0; i < shown.length; i++)
                        Expanded(
                          child: Container(
                            height: maxV <= 0
                                ? ds.space(3)
                                : (shown[i].amount / maxV * barsHeight).clamp(
                                    ds.space(3),
                                    barsHeight,
                                  ),
                            decoration: ShapeDecoration(
                              color: i == nowIndex
                                  ? ds.brand.brandBackgroundPrimary
                                  : i == peak
                                  ? peakColor
                                  : base,
                              shape: DsShape.adaptive(
                                borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(ds.radius.xs),
                                  bottom: Radius.circular(ds.radius.xs / 2),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              DsGap.v(ds.space.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final h in ticks)
                    DsText.caption2(
                      '$h',
                      color: ds.color.globalForegroundTertiary,
                    ),
                ],
              ),
              DsGap.v(ds.space.xs2),
              DsText.caption2(
                tr.homeBusinessTime(_zoneName(getIt<BusinessClock>().zone)),
                color: ds.color.globalForegroundTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// "Africa/Khartoum" -> "Khartoum".
  static String _zoneName(String zone) =>
      zone.split('/').last.replaceAll('_', ' ');

  static int _hour(String label) => int.tryParse(label.split(':').first) ?? 0;
}

/// Hourly bars when some hour is below zero: positive bars stand on a zero
/// line, negative bars hang under it in the negative color.
class _SignedHourBars extends StatelessWidget {
  const _SignedHourBars({
    required this.values,
    required this.height,
    required this.peak,
    required this.nowIndex,
    required this.base,
    required this.peakColor,
  });

  final List<double> values;
  final double height;
  final int peak;
  final int nowIndex;
  final Color base;
  final Color peakColor;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final maxV = values
        .reduce((a, b) => a > b ? a : b)
        .clamp(0.0, double.infinity);
    final minV = values.reduce((a, b) => a < b ? a : b);
    final span = maxV - minV;
    final unit = span <= 0 ? 0.0 : height / span;
    final zeroY = maxV * unit;
    final stub = ds.space(3);
    return SizedBox(
      height: height,
      child: Stack(
        children: [
          Positioned.fill(
            top: zeroY,
            bottom: height - zeroY - 1,
            child: ColoredBox(color: ds.color.globalBackgroundMuted),
          ),
          Row(
            spacing: ds.space.xs2,
            children: [
              for (var i = 0; i < values.length; i++)
                Expanded(
                  child: Stack(
                    children: [
                      if (values[i] != 0)
                        Positioned(
                          left: 0,
                          right: 0,
                          top: values[i] > 0
                              ? zeroY - (values[i] * unit).clamp(stub, height)
                              : zeroY,
                          height: (values[i].abs() * unit).clamp(stub, height),
                          child: DecoratedBox(
                            decoration: ShapeDecoration(
                              color: values[i] < 0
                                  ? ds.color.systemNegativeBackgroundPrimary
                                  : i == nowIndex
                                  ? ds.brand.brandBackgroundPrimary
                                  : i == peak
                                  ? peakColor
                                  : base,
                              shape: DsShape.adaptive(
                                borderRadius: BorderRadius.circular(
                                  ds.radius.xs,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
