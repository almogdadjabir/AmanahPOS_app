import 'dart:math' as math;

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/features/inventory/data/local/expiry_report_store.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';

/// Text drawn inside the chart (already translated).
class ExpiryChartLabels {
  const ExpiryChartLabels({
    required this.earlier,
    required this.today,
    required this.end,
    required this.max,
  });

  final String earlier;
  final String today;

  /// Label of the last bar ("+30 d").
  final String end;

  /// Value of the top gridline ("60k").
  final String max;

  @override
  bool operator ==(Object other) =>
      other is ExpiryChartLabels &&
      other.earlier == earlier &&
      other.today == today &&
      other.end == end &&
      other.max == max;

  @override
  int get hashCode => Object.hash(earlier, today, end, max);
}

/// Thin rounded bars, one per day (a week in the 90 day view): red already
/// expired, amber the next 7 days, teal later. A dashed line marks today.
/// Touch and drag selects a bar; letting go clears it. The bars read in the
/// text direction (mirrored in Arabic) and the numbers stay left to right.
class ExpiryChartView extends StatelessWidget {
  const ExpiryChartView({
    super.key,
    required this.data,
    required this.byCost,
    required this.scrub,
    required this.onScrub,
    required this.labels,
    required this.semanticsLabel,
    this.height = 150,
  });

  final ExpiryChartData data;
  final bool byCost;
  final int? scrub;
  final ValueChanged<int?> onScrub;
  final ExpiryChartLabels labels;
  final String semanticsLabel;
  final double height;

  int _bucketAt(double x, double width, bool rtl) {
    final n = data.buckets.length;
    final f = (x / width).clamp(0.0, 0.9999);
    final i = (f * n).floor();
    return rtl ? n - 1 - i : i;
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.color;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final range = data.range;
    final weekBars = (7 / range.bucketDays).ceil();
    final values = [for (final b in data.buckets) byCost ? b.cost : b.units];
    final kinds = [
      for (var i = 0; i < values.length; i++)
        i < range.todayBucket
            ? 0
            : i < range.todayBucket + weekBars
            ? 1
            : 2,
    ];
    return Semantics(
      label: semanticsLabel,
      container: true,
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            void at(Offset local) {
              final i = _bucketAt(local.dx, w, rtl);
              if (i != scrub) {
                HapticFeedback.selectionClick();
                onScrub(i);
              }
            }

            // A horizontal drag recognizer, so a vertical swipe on the chart
            // still scrolls the page (the drag-cancel clears the scrub).
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragDown: (d) => at(d.localPosition),
              onHorizontalDragUpdate: (d) => at(d.localPosition),
              onHorizontalDragEnd: (_) => onScrub(null),
              onHorizontalDragCancel: () => onScrub(null),
              child: SizedBox(
                height: height,
                width: w,
                child: CustomPaint(
                  painter: _ChartPainter(
                    values: values,
                    kinds: kinds,
                    todayBucket: range.todayBucket,
                    scrub: scrub,
                    rtl: rtl,
                    labels: labels,
                    labelStyle: ds.text.caption2,
                    expired: c.systemNegativeForegroundPrimary,
                    soon: c.systemWarningForegroundPrimary,
                    later: ds.brand.brandBackgroundPrimary.withValues(
                      alpha: DsOpacity.o60,
                    ),
                    axis: c.globalForegroundTertiary,
                    grid: c.globalBackgroundMuted,
                    ink: c.globalForegroundPrimary,
                    muted: c.globalForegroundTertiary,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.values,
    required this.kinds,
    required this.todayBucket,
    required this.scrub,
    required this.rtl,
    required this.labels,
    required this.labelStyle,
    required this.expired,
    required this.soon,
    required this.later,
    required this.axis,
    required this.grid,
    required this.ink,
    required this.muted,
  });

  final List<double> values;
  final List<int> kinds;
  final int todayBucket;
  final int? scrub;
  final bool rtl;
  final ExpiryChartLabels labels;
  final TextStyle labelStyle;
  final Color expired;
  final Color soon;
  final Color later;
  final Color axis;
  final Color grid;
  final Color ink;
  final Color muted;

  static const double _maxCorner = 3;

  TextPainter _text(String s, Color c) => TextPainter(
    text: TextSpan(
      text: s,
      style: labelStyle.copyWith(color: c),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    final n = values.length;
    if (n == 0) return;
    final label = _text(labels.today, muted);
    final top = label.height + 4;
    final bottom = size.height - label.height - 6;
    final h = bottom - top;
    if (h <= 0) return;
    final slot = size.width / n;
    final barW = (slot * 0.62).clamp(2.0, 14.0);
    var maxV = 0.0;
    for (final v in values) {
      if (v > maxV) maxV = v;
    }
    double xOf(int i) => rtl ? (n - 1 - i) * slot : i * slot;

    // Gridline at the top with its value, and the baseline.
    final gp = Paint()
      ..color = grid
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, top), Offset(size.width, top), gp);
    final maxText = _text(labels.max, muted);
    maxText.paint(
      canvas,
      Offset(rtl ? size.width - maxText.width : 0, top - maxText.height - 1),
    );
    canvas.drawLine(
      Offset(0, bottom),
      Offset(size.width, bottom),
      Paint()
        ..color = axis
        ..strokeWidth = 1,
    );

    for (var i = 0; i < n; i++) {
      final v = values[i];
      if (v <= 0 || maxV <= 0) continue;
      final bh = (v / maxV * h).clamp(2.0, h);
      final base = switch (kinds[i]) {
        0 => expired,
        1 => soon,
        _ => later,
      };
      final dim = scrub != null && scrub != i;
      final cx = xOf(i) + slot / 2;
      final corner = math.min(barW / 2, _maxCorner);
      final r = Radius.circular(corner);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(cx - barW / 2, bottom - bh, barW, bh),
          topLeft: r,
          topRight: r,
        ),
        Paint()..color = dim ? base.withValues(alpha: 0.3) : base,
      );
    }

    // Today: dashed line at the start of its bar.
    final tx = rtl ? (n - todayBucket) * slot : todayBucket * slot;
    final dash = Paint()
      ..color = ink.withValues(alpha: 0.5)
      ..strokeWidth = 1;
    for (double y = top - 2; y < bottom; y += 6) {
      canvas.drawLine(Offset(tx, y), Offset(tx, y + 3), dash);
    }

    final s = scrub;
    if (s != null) {
      final sx = xOf(s) + slot / 2;
      canvas.drawLine(
        Offset(sx, top - 2),
        Offset(sx, bottom),
        Paint()
          ..color = ink
          ..strokeWidth = 1,
      );
    }

    // Axis labels: the start, today, the end. The start is dropped when it
    // would run into "Today".
    final ly = bottom + 4;
    final earlier = _text(labels.earlier, muted);
    final today = _text(labels.today, muted);
    final end = _text(labels.end, muted);
    final todayLeft = rtl ? tx - 3 - today.width : tx + 3;
    final startEdge = rtl ? size.width - earlier.width : 0.0;
    final startDist = rtl ? size.width - tx : tx;
    if (earlier.width + 6 <= startDist) {
      earlier.paint(canvas, Offset(startEdge, ly));
    }
    today.paint(
      canvas,
      Offset(todayLeft.clamp(0.0, size.width - today.width), ly),
    );
    end.paint(canvas, Offset(rtl ? 0 : size.width - end.width, ly));
  }

  @override
  bool shouldRepaint(_ChartPainter o) =>
      !listEquals(o.values, values) ||
      !listEquals(o.kinds, kinds) ||
      o.scrub != scrub ||
      o.rtl != rtl ||
      o.expired != expired ||
      o.soon != soon ||
      o.later != later ||
      o.labels != labels ||
      o.labelStyle != labelStyle;
}

/// Compact number for an axis ("60k", "1.9M").
String compactNumber(double v) {
  final a = v.abs();
  String trim(double x) {
    final s = x.toStringAsFixed(x >= 100 || x == x.roundToDouble() ? 0 : 1);
    return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
  }

  if (a >= 1e9) return '${trim(v / 1e9)}B';
  if (a >= 1e6) return '${trim(v / 1e6)}M';
  if (a >= 1e3) return '${trim(v / 1e3)}k';
  return trim(v);
}
