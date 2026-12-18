import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/features/inventory/presentation/widgets/expiry_chart.dart'
    show compactNumber;
import 'package:amana_pos/features/reports_share/report_share_doc.dart';
import 'package:amana_pos/features/reports_share/widgets/scrub_bar_chart.dart';
import 'package:flutter/material.dart'
    show Material, MaterialType, Theme, ThemeExtension;
import 'package:flutter/widgets.dart';

/// The branded page that becomes the shared picture and PDF: light surface,
/// brand teal, a fixed width, never following the phone's theme, font size or
/// zoom (so it looks the same on every phone and in every chat). It pins the
/// design system to its light tokens at scale 1.
class ReportSharePage extends StatelessWidget {
  const ReportSharePage({super.key, required this.doc});

  final ReportShareDoc doc;

  static const double width = 390;

  static final DsColors _c = DsColors.light;
  static Color get ink => _c.globalForegroundPrimary;
  static Color get grey => _c.globalForegroundSecondary;
  static Color get brand => _c.accentAmanaBackgroundPrimary;
  static Color get rule => _c.globalBackgroundMuted;
  static Color get good => _c.systemPositiveForegroundPrimary;
  static Color get bad => _c.systemNegativeForegroundPrimary;
  static List<Color> get palette => [
    _c.accentAmanaBackgroundPrimary,
    _c.accentOrangeBackgroundPrimary,
    _c.accentSkyBackgroundPrimary,
    _c.accentVioletBackgroundPrimary,
    _c.accentPinkBackgroundPrimary,
    _c.globalForegroundTertiary,
  ];

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.maybeOf(context) ?? const MediaQueryData();
    return MediaQuery(
      data: media.copyWith(textScaler: TextScaler.noScaling),
      child: Directionality(
        textDirection: doc.isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: Theme(
          data: Theme.of(context).copyWith(
            extensions: const <ThemeExtension<dynamic>>[
              DsTheme(mode: DsThemeMode.light, scale: DsTypeScale.regular),
            ],
          ),
          // The page is drawn in a bare overlay: without a Material above
          // it every line gets Flutter's yellow "no style" underline.
          child: Material(
            type: MaterialType.transparency,
            child: DsScaleScope.fixed(scale: 1, child: _Page(doc: doc)),
          ),
        ),
      ),
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({required this.doc});

  final ReportShareDoc doc;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final d = doc;
    final chart = d.chart;
    final grey = ReportSharePage.grey;
    return Container(
      width: ReportSharePage.width,
      color: ds.color.globalBackgroundElevated,
      padding: EdgeInsets.fromLTRB(
        ds.space.lg + ds.space.xs2 / 2,
        ds.space.xl,
        ds.space.lg + ds.space.xs2 / 2,
        ds.space.md + ds.space.xs2 / 2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (d.businessName.isNotEmpty)
            DsText.footnote(d.businessName, color: ReportSharePage.brand),
          DsText.title1(d.title),
          DsText.footnote(d.rangeLabel, color: grey),
          if (d.headlineValue != null) ...[
            DsGap.v(ds.space.md),
            if (d.headlineLabel != null)
              DsText.footnote(d.headlineLabel!, color: grey),
            // Amount and unit stay side by side; the unit follows the number.
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                spacing: ds.space.xs2,
                children: [
                  Flexible(child: DsText.title1(d.headlineValue!, maxLines: 1)),
                  if (d.headlineUnit != null)
                    DsText.headline(d.headlineUnit!, color: grey),
                ],
              ),
            ),
            if (d.deltaText != null)
              Directionality(
                textDirection: TextDirection.ltr,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: DsText.footnote(
                    d.deltaText!,
                    color: d.deltaUp == null
                        ? grey
                        : d.deltaUp!
                        ? ReportSharePage.good
                        : ReportSharePage.bad,
                  ),
                ),
              ),
            if (d.subLine != null) DsText.footnote(d.subLine!, color: grey),
          ],
          if (chart != null && chart.values.isNotEmpty) ...[
            DsGap.v(ds.space.md),
            ScrubBarChart(
              values: chart.values,
              marks: chart.marks,
              barColors: chart.barColors,
              highlight: chart.highlight,
              axisLabels: chart.axisLabels,
              maxLabel: chart.maxLabel.isEmpty
                  ? compactNumber(
                      chart.values.fold<double>(0, (a, b) => b > a ? b : a),
                    )
                  : chart.maxLabel,
              minLabel: chart.minLabel,
              height: ds.space(130),
              rtl: d.isRtl,
              textScaler: TextScaler.noScaling,
              colors: BarChartColors(
                bar: ReportSharePage.brand,
                ink: ReportSharePage.ink,
                muted: grey,
                grid: ReportSharePage.rule,
                axis: ds.color.globalForegroundDisabled,
                labelStyle: ds.text.caption2,
                negative: ds.color.systemNegativeBackgroundPrimary,
              ),
            ),
            if (chart.legend.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(top: ds.space.xs),
                child: Wrap(
                  spacing: ds.space.sm,
                  runSpacing: ds.space.xs2 / 2,
                  children: [
                    for (var i = 0; i < chart.legend.length; i++)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: ds.space.xs2,
                        children: [
                          if (chart.legendColors != null &&
                              i < chart.legendColors!.length)
                            Container(
                              width: ds.space.xs,
                              height: ds.space.xs,
                              decoration: ShapeDecoration(
                                color: chart.legendColors![i],
                                shape: DsShape.adaptive(
                                  borderRadius: BorderRadius.circular(
                                    ds.radius.xs / 2,
                                  ),
                                ),
                              ),
                            ),
                          DsText.caption2(chart.legend[i], color: grey),
                        ],
                      ),
                  ],
                ),
              ),
          ],
          if (d.insights.isNotEmpty) ...[
            DsGap.v(ds.space.md),
            for (final line in d.insights)
              Padding(
                padding: EdgeInsets.only(bottom: ds.space.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: ds.space.xs,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(top: ds.space.xs),
                      child: Container(
                        width: ds.space(6),
                        height: ds.space(6),
                        decoration: BoxDecoration(
                          color: ReportSharePage.brand,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Expanded(child: DsText.subheadline(line)),
                  ],
                ),
              ),
          ],
          if (d.stacked != null) ...[
            DsGap.v(ds.space.sm),
            DsText.headline(d.stacked!.title),
            DsGap.v(ds.space.xs),
            _Stacked(segments: d.stacked!.segments),
          ],
          for (final s in d.sections) ...[
            DsGap.v(ds.space.md),
            DsText.headline(s.title),
            for (final r in s.rows) _Row(row: r),
          ],
          DsGap.v(ds.space.md),
          const DsDivider(),
          DsGap.v(ds.space.xs),
          Row(
            children: [
              Expanded(child: DsText.caption2(d.updatedText, color: grey)),
              DsText.caption2(d.footerText, color: ReportSharePage.brand),
            ],
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.row});

  final ShareRow row;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final f = row.fraction;
    return Padding(
      padding: EdgeInsets.only(top: ds.space.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ds.space.xs2 / 2,
        children: [
          LayoutBuilder(
            builder: (context, box) => Row(
              spacing: ds.space.xs,
              children: [
                Expanded(child: DsText.subheadline(row.label)),
                // A long value (amount with its refunded part) wraps inside
                // 62% of the row instead of running off the page.
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: box.maxWidth * 0.62),
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: DsText.subheadline(row.value, align: TextAlign.end),
                  ),
                ),
              ],
            ),
          ),
          if (f != null)
            Container(
              height: ds.space(5),
              alignment: AlignmentDirectional.centerStart,
              decoration: ShapeDecoration(
                color: ds.color.globalBackgroundMuted,
                shape: DsShape.adaptive(
                  borderRadius: BorderRadius.circular(ds.radius.xs),
                ),
              ),
              child: FractionallySizedBox(
                widthFactor: f.isNaN ? 0 : f.clamp(0.0, 1.0),
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: ReportSharePage.brand,
                    shape: DsShape.adaptive(
                      borderRadius: BorderRadius.circular(ds.radius.xs),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Stacked extends StatelessWidget {
  const _Stacked({required this.segments});

  final List<ShareSegment> segments;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final palette = ReportSharePage.palette;
    final live = segments.where((s) => s.fraction > 0).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ds.space.xs,
      children: [
        DsClip(
          borderRadius: BorderRadius.circular(ds.radius.xs),
          child: SizedBox(
            height: ds.space(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: ds.space.xs2 / 2,
              children: [
                for (final s in live)
                  Expanded(
                    flex: (s.fraction * 1000).round().clamp(1, 1000),
                    child: ColoredBox(
                      color: palette[segments.indexOf(s) % palette.length],
                    ),
                  ),
              ],
            ),
          ),
        ),
        for (var i = 0; i < segments.length; i++)
          Row(
            spacing: ds.space.xs,
            children: [
              Container(
                width: ds.space(9),
                height: ds.space(9),
                decoration: ShapeDecoration(
                  color: palette[i % palette.length],
                  shape: DsShape.adaptive(
                    borderRadius: BorderRadius.circular(ds.radius.xs / 2),
                  ),
                ),
              ),
              Expanded(child: DsText.subheadline(segments[i].label)),
              Directionality(
                textDirection: TextDirection.ltr,
                child: DsText.subheadline(segments[i].valueText),
              ),
            ],
          ),
      ],
    );
  }
}
