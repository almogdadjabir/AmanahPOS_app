import 'package:amana_design_system/amana_design_system.dart' show DsRadius;
import 'package:flutter/foundation.dart' show listEquals, mapEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Colours of one chart (the app passes theme tokens, the shared page fixed
/// light ones).
class BarChartColors {
  const BarChartColors({
    required this.bar,
    required this.ink,
    required this.muted,
    required this.grid,
    required this.axis,
    required this.labelStyle,
  });

  final Color bar;
  final Color ink;
  final Color muted;
  final Color grid;
  final Color axis;

  /// Axis and value labels (a design-system caption style).
  final TextStyle labelStyle;
}

/// Thin rounded bars on ONE axis (a top gridline with its value and a
/// baseline), an optional dash per bar for the last period, an optional
/// highlighted bar (the peak) and touch scrubbing: put a finger on the chart
/// and [onScrub] gets the bar under it; letting go sends null. Without
/// [onScrub] the chart is a still picture (used by the shared page). Bars
/// read in the text direction (mirrored in Arabic); labels stay left to right.
class ScrubBarChart extends StatelessWidget {
  const ScrubBarChart({
    super.key,
    required this.values,
    required this.colors,
    this.marks,
    this.barColors,
    this.highlight,
    this.scrub,
    this.onScrub,
    this.axisLabels = const {},
    this.maxLabel = '',
    this.height = 150,
    this.semanticsLabel,
    this.rtl,
    this.textScaler,
  });

  final List<double> values;
  final List<double>? marks;

  /// One colour per bar (expiry: expired / this week / later); null: all
  /// [BarChartColors.bar].
  final List<Color>? barColors;
  final int? highlight;
  final int? scrub;
  final ValueChanged<int?>? onScrub;
  final Map<int, String> axisLabels;
  final String maxLabel;
  final double height;
  final String? semanticsLabel;
  final BarChartColors colors;

  /// Forces the direction (the shared page); null follows the context.
  final bool? rtl;
  final TextScaler? textScaler;

  int _barAt(double x, double width, bool isRtl) {
    final n = values.length;
    final f = (x / width).clamp(0.0, 0.9999);
    final i = (f * n).floor();
    return isRtl ? n - 1 - i : i;
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = rtl ?? Directionality.of(context) == TextDirection.rtl;
    final scaler =
        textScaler ??
        MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2);
    Widget chart = LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final paint = SizedBox(
          height: height,
          width: w,
          child: CustomPaint(
            painter: _Painter(
              values: values,
              marks: marks,
              barColors: barColors,
              highlight: highlight,
              scrub: scrub,
              rtl: isRtl,
              labels: axisLabels,
              maxLabel: maxLabel,
              scaler: scaler,
              colors: colors,
            ),
          ),
        );
        final cb = onScrub;
        if (cb == null || values.isEmpty) return paint;
        void at(Offset local) {
          final i = _barAt(local.dx, w, isRtl);
          if (i != scrub) {
            HapticFeedback.selectionClick();
            cb(i);
          }
        }

        // A horizontal drag recognizer, so a vertical swipe on the chart
        // still scrolls the page (the drag-cancel clears the scrub).
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragDown: (d) => at(d.localPosition),
          onHorizontalDragUpdate: (d) => at(d.localPosition),
          onHorizontalDragEnd: (_) => cb(null),
          onHorizontalDragCancel: () => cb(null),
          child: paint,
        );
      },
    );
    if (semanticsLabel != null) {
      chart = Semantics(
        label: semanticsLabel,
        container: true,
        child: ExcludeSemantics(child: chart),
      );
    }
    return chart;
  }
}

class _Painter extends CustomPainter {
  _Painter({
    required this.values,
    required this.marks,
    required this.barColors,
    required this.highlight,
    required this.scrub,
    required this.rtl,
    required this.labels,
    required this.maxLabel,
    required this.scaler,
    required this.colors,
  });

  final List<double> values;
  final List<double>? marks;
  final List<Color>? barColors;
  final int? highlight;
  final int? scrub;
  final bool rtl;
  final Map<int, String> labels;
  final String maxLabel;
  final TextScaler scaler;
  final BarChartColors colors;

  Color _barColor(int i) {
    final c = barColors;
    return c != null && i < c.length ? c[i] : colors.bar;
  }

  TextPainter _text(String s) => TextPainter(
    text: TextSpan(
      text: s,
      style: colors.labelStyle.copyWith(color: colors.muted),
    ),
    textDirection: TextDirection.ltr,
    textScaler: scaler,
    maxLines: 1,
  )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    final n = values.length;
    if (n == 0) return;
    final lh = _text('0').height;
    final top = lh + 4;
    final bottom = size.height - lh - 6;
    final h = bottom - top;
    if (h <= 0) return;
    final slot = size.width / n;
    final barW = (slot * 0.62).clamp(2.0, 14.0);
    var maxV = 0.0;
    for (final v in values) {
      if (v > maxV) maxV = v;
    }
    for (final v in marks ?? const <double>[]) {
      if (v > maxV) maxV = v;
    }
    double cx(int i) => (rtl ? (n - 1 - i) : i) * slot + slot / 2;

    canvas.drawLine(
      Offset(0, top),
      Offset(size.width, top),
      Paint()
        ..color = colors.grid
        ..strokeWidth = 1,
    );
    if (maxLabel.isNotEmpty) {
      final t = _text(maxLabel);
      t.paint(
        canvas,
        Offset(rtl ? size.width - t.width : 0, top - t.height - 1),
      );
    }
    canvas.drawLine(
      Offset(0, bottom),
      Offset(size.width, bottom),
      Paint()
        ..color = colors.axis
        ..strokeWidth = 1,
    );

    final r = Radius.circular(barW / 2 < DsRadius.xs ? barW / 2 : DsRadius.xs);
    for (var i = 0; i < n; i++) {
      final v = values[i];
      if (v <= 0 || maxV <= 0) continue;
      final bh = (v / maxV * h).clamp(2.0, h);
      final isPeak = highlight == i;
      final dim = scrub != null ? scrub != i : (highlight != null && !isPeak);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(cx(i) - barW / 2, bottom - bh, barW, bh),
          topLeft: r,
          topRight: r,
        ),
        Paint()
          ..color = dim ? _barColor(i).withValues(alpha: 0.35) : _barColor(i),
      );
    }

    final m = marks;
    if (m != null && maxV > 0) {
      final dash = Paint()
        ..color = colors.ink.withValues(alpha: 0.6)
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < n && i < m.length; i++) {
        if (m[i] <= 0) continue;
        final y = bottom - (m[i] / maxV * h).clamp(1.0, h);
        final half = (barW / 2 + 2).clamp(3.0, slot / 2);
        canvas.drawLine(Offset(cx(i) - half, y), Offset(cx(i) + half, y), dash);
      }
    }

    final s = scrub;
    if (s != null && s >= 0 && s < n) {
      canvas.drawLine(
        Offset(cx(s), top - 2),
        Offset(cx(s), bottom),
        Paint()
          ..color = colors.ink
          ..strokeWidth = 1,
      );
    }

    // Axis labels, centred under their bar; one that would touch the one
    // before it is skipped.
    final ly = bottom + 4;
    final keys = labels.keys.where((k) => k >= 0 && k < n).toList()..sort();
    double? lastEnd;
    for (final k in rtl ? keys.reversed : keys) {
      final t = _text(labels[k]!);
      final left = (cx(k) - t.width / 2).clamp(0.0, size.width - t.width);
      // Walking from the left edge: in RTL the keys come reversed, so the
      // order on screen is still left to right.
      if (lastEnd != null && left < lastEnd + 4) continue;
      t.paint(canvas, Offset(left, ly));
      lastEnd = left + t.width;
    }
  }

  @override
  bool shouldRepaint(_Painter o) =>
      !listEquals(o.values, values) ||
      !listEquals(o.marks, marks) ||
      !listEquals(o.barColors, barColors) ||
      o.highlight != highlight ||
      o.scrub != scrub ||
      o.rtl != rtl ||
      !mapEquals(o.labels, labels) ||
      o.maxLabel != maxLabel ||
      o.scaler != scaler ||
      o.colors.bar != colors.bar ||
      o.colors.ink != colors.ink;
}
