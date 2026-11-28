import 'package:amana_pos/features/inventory/presentation/widgets/expiry_chart.dart'
    show compactNumber;
import 'package:amana_pos/features/reports_share/report_share_doc.dart';
import 'package:amana_pos/features/reports_share/widgets/scrub_bar_chart.dart';
import 'package:flutter/material.dart';

/// The branded page that becomes the shared picture and PDF: white, black
/// ink, brand teal, a fixed width, never following the phone's theme, font
/// size or zoom (so it looks the same on every phone and in every chat).
class ReportSharePage extends StatelessWidget {
  const ReportSharePage({super.key, required this.doc});

  final ReportShareDoc doc;

  static const double width = 390;
  static const Color ink = Color(0xFF111111);
  static const Color grey = Color(0xFF5A5A5A);
  static const Color brand = Color(0xFF0F766E);
  static const Color rule = Color(0xFFE3E0D8);
  static const Color good = Color(0xFF0E6B4E);
  static const Color bad = Color(0xFFB3261E);
  static const String _font = 'Selawik';
  static const List<String> _fallback = ['IBMPlexSansArabic'];
  static const List<Color> palette = [
    Color(0xFF0F766E),
    Color(0xFFD97706),
    Color(0xFF2D5B88),
    Color(0xFF7C3AED),
    Color(0xFFDB2777),
    Color(0xFF64748B),
  ];

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.maybeOf(context) ?? const MediaQueryData();
    final d = doc;
    final chart = d.chart;
    return MediaQuery(
      data: media.copyWith(textScaler: TextScaler.noScaling),
      child: Directionality(
        textDirection: d.isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: DefaultTextStyle(
          style: const TextStyle(
            fontFamily: _font,
            fontFamilyFallback: _fallback,
            fontSize: 13,
            color: ink,
            fontWeight: FontWeight.w400,
            decoration: TextDecoration.none,
          ),
          child: Container(
            width: width,
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (d.businessName.isNotEmpty)
                  Text(
                    d.businessName,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: brand,
                    ),
                  ),
                const SizedBox(height: 2),
                Text(
                  d.title,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(d.rangeLabel, style: const TextStyle(color: grey)),
                if (d.headlineValue != null) ...[
                  const SizedBox(height: 18),
                  if (d.headlineLabel != null)
                    Text(d.headlineLabel!, style: const TextStyle(color: grey)),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: d.headlineValue,
                              style: const TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.w700,
                                height: 1.15,
                              ),
                            ),
                            if (d.headlineUnit != null)
                              TextSpan(
                                text: ' ${d.headlineUnit}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: grey,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (d.deltaText != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            d.deltaText!,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: d.deltaUp == null
                                  ? grey
                                  : d.deltaUp!
                                  ? good
                                  : bad,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (d.subLine != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        d.subLine!,
                        style: const TextStyle(color: grey),
                      ),
                    ),
                ],
                if (chart != null && chart.values.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  ScrubBarChart(
                    values: chart.values,
                    marks: chart.marks,
                    barColors: chart.barColors,
                    highlight: chart.highlight,
                    axisLabels: chart.axisLabels,
                    maxLabel: chart.maxLabel.isEmpty
                        ? compactNumber(
                            chart.values.fold<double>(
                              0,
                              (a, b) => b > a ? b : a,
                            ),
                          )
                        : chart.maxLabel,
                    height: 130,
                    rtl: d.isRtl,
                    textScaler: TextScaler.noScaling,
                    colors: const BarChartColors(
                      bar: brand,
                      ink: ink,
                      muted: grey,
                      grid: rule,
                      axis: Color(0xFFBDB8AC),
                    ),
                  ),
                  if (chart.legend.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 2,
                        children: [
                          for (var i = 0; i < chart.legend.length; i++)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (chart.legendColors != null &&
                                    i < chart.legendColors!.length) ...[
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: chart.legendColors![i],
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  chart.legend[i],
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: grey,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                ],
                if (d.insights.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  for (final line in d.insights)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 6),
                            child: SizedBox(
                              width: 6,
                              height: 6,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: brand,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              line,
                              style: const TextStyle(height: 1.35),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                if (d.stacked != null) ...[
                  const SizedBox(height: 14),
                  _title(d.stacked!.title),
                  const SizedBox(height: 8),
                  _Stacked(segments: d.stacked!.segments),
                ],
                for (final s in d.sections) ...[
                  const SizedBox(height: 16),
                  _title(s.title),
                  for (final r in s.rows) _Row(row: r),
                ],
                const SizedBox(height: 18),
                const Divider(height: 1, color: rule),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        d.updatedText,
                        style: const TextStyle(fontSize: 11, color: grey),
                      ),
                    ),
                    Text(
                      d.footerText,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: brand,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Widget _title(String t) => Text(
    t,
    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
  );
}

class _Row extends StatelessWidget {
  const _Row({required this.row});

  final ShareRow row;

  @override
  Widget build(BuildContext context) {
    final f = row.fraction;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(row.label)),
              const SizedBox(width: 8),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  row.value,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          if (f != null) ...[
            const SizedBox(height: 3),
            Container(
              height: 5,
              alignment: AlignmentDirectional.centerStart,
              decoration: BoxDecoration(
                color: const Color(0xFFEEEBE4),
                borderRadius: BorderRadius.circular(3),
              ),
              child: FractionallySizedBox(
                widthFactor: f.isNaN ? 0 : f.clamp(0.0, 1.0),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: ReportSharePage.brand,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
          ],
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
    final live = segments.where((s) => s.fraction > 0).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 12,
            child: Row(
              children: [
                for (var i = 0; i < live.length; i++) ...[
                  if (i > 0) const SizedBox(width: 2),
                  Expanded(
                    flex: (live[i].fraction * 1000).round().clamp(1, 1000),
                    child: ColoredBox(
                      color:
                          ReportSharePage.palette[segments.indexOf(live[i]) %
                              ReportSharePage.palette.length],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        for (var i = 0; i < segments.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: ReportSharePage
                        .palette[i % ReportSharePage.palette.length],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(child: Text(segments[i].label)),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    segments[i].valueText,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
