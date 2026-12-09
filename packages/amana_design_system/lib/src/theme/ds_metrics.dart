import 'package:flutter/widgets.dart';

import '../generated/ds_typography.g.dart';

/// Maps the Figma frame onto the real device so a screen keeps the design's
/// proportions everywhere instead of being pinned to one handset size.
///
/// The curve is deliberately continuous: one base frame, clamped at both ends.
/// An earlier version re-based onto a separate tablet frame past a breakpoint,
/// which made the design *shrink* as the screen grew — at the 768 boundary a
/// one-pixel change snapped everything down 23%, which a user dragging an iPad
/// Split View divider would watch happen live. Large screens are handled by
/// constraining content width (see [maxContentWidth]), not by rescaling type.
@immutable
class DsMetrics {
  const DsMetrics({required this.scale});

  // Figma's phone frame (iPhone 16 Pro). The status-field viewport mapping in
  // `ds_status_view.dart` already assumes this width.
  static const double baseWidth = 402;

  // Past this, a layout should centre and cap its content rather than let the
  // design stretch. Scaling already plateaus at [maxScale] by this point.
  static const double maxContentWidth = 600;

  // Keeps very small and very large devices from distorting the design.
  static const double minScale = 0.85;
  static const double maxScale = 1.30;

  // Type size is owned by the Figma variables (`Core.Typography`, which
  // defines the regular and large sets) and by [scale]. The OS font setting is
  // deliberately NOT applied on top: it compounded with the large set and
  // broke every layout. The in-app "Larger Text" control switches the Figma
  // large set, and that is the sanctioned way to enlarge type.

  final double scale;

  factory DsMetrics.forWidth(double width) =>
      DsMetrics(scale: (width / baseWidth).clamp(minScale, maxScale));

  static DsMetrics of(BuildContext context) =>
      _DsMetricsScope.maybeOf(context) ?? DsMetrics.forWidth(MediaQuery.sizeOf(context).width);

  double dp(double value) => value * scale;

  double sp(double value) => value * scale;

  EdgeInsets all(double value) => EdgeInsets.all(dp(value));

  EdgeInsets symmetric({double horizontal = 0, double vertical = 0}) =>
      EdgeInsets.symmetric(horizontal: dp(horizontal), vertical: dp(vertical));

  EdgeInsets only({double left = 0, double top = 0, double right = 0, double bottom = 0}) =>
      EdgeInsets.only(left: dp(left), top: dp(top), right: dp(right), bottom: dp(bottom));

  EdgeInsetsDirectional onlyDirectional({
    double start = 0,
    double top = 0,
    double end = 0,
    double bottom = 0,
  }) =>
      EdgeInsetsDirectional.only(start: dp(start), top: dp(top), end: dp(end), bottom: dp(bottom));

  @override
  bool operator ==(Object other) => other is DsMetrics && other.scale == scale;

  @override
  int get hashCode => scale.hashCode;
}

class DsScaleScope extends StatelessWidget {
  const DsScaleScope({required this.child, super.key}) : fixedScale = null;

  const DsScaleScope.fixed({required double scale, required this.child, super.key})
    : fixedScale = scale;

  final Widget child;
  final double? fixedScale;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return _DsMetricsScope(
      metrics: fixedScale == null
          ? DsMetrics.forWidth(media.size.width)
          : DsMetrics(scale: fixedScale!),
      child: media.textScaler == TextScaler.noScaling
          ? child
          : MediaQuery(
              data: media.copyWith(textScaler: TextScaler.noScaling),
              child: child,
            ),
    );
  }
}

class _DsMetricsScope extends InheritedWidget {
  const _DsMetricsScope({required this.metrics, required super.child});

  final DsMetrics metrics;

  static DsMetrics? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_DsMetricsScope>()?.metrics;

  @override
  bool updateShouldNotify(_DsMetricsScope oldWidget) => oldWidget.metrics != metrics;
}

extension DsTextStylesScaling on DsTextStyles {
  static final Map<(DsTextStyles, double), DsTextStyles> _cache = {};

  DsTextStyles scaled(DsMetrics metrics) {
    if (metrics.scale == 1) return this;
    return _cache.putIfAbsent((this, metrics.scale), () {
      TextStyle s(TextStyle t) => t.copyWith(
        fontSize: metrics.sp(t.fontSize!),
        letterSpacing: t.letterSpacing == null ? null : metrics.dp(t.letterSpacing!),
      );
      return DsTextStyles(
        largeTitle: s(largeTitle),
        title1: s(title1),
        title2: s(title2),
        title3: s(title3),
        headline: s(headline),
        body: s(body),
        callout: s(callout),
        subheadline: s(subheadline),
        footnote: s(footnote),
        caption1: s(caption1),
        caption2: s(caption2),
      );
    });
  }
}
