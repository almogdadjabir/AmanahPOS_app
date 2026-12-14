import 'package:flutter/material.dart';

import '../generated/ds_palette.g.dart';
import '../generated/ds_brand.g.dart';

/// Apple-style layering on top of the generated colour tiers.
///
/// A container and the components inside it always differ by one step:
/// page (`base`) -> card (`elevated`) -> sheet (`elevated`) -> control inside
/// a sheet ([elevatedFill]). Hand-written because the generated tiers have no
/// "component inside an elevated surface" step.
@immutable
class DsLayers {
  const DsLayers(this._mode);

  final DsThemeMode _mode;

  bool get isDark => _mode == DsThemeMode.dark || _mode == DsThemeMode.darkHc;

  /// Fields, chips, grouped cards and segmented thumbs that sit **inside** a
  /// sheet or dialog (Apple's secondary grouped background on an elevated
  /// background). Never equal to the sheet colour.
  Color get elevatedFill => isDark ? const Color(0xFF2C2C2E) : DsPalette.gray100;

  /// Barrier behind sheets and dialogs.
  Color get scrim => const Color(0x59000000);

  /// Separator hairline colour: a low-opacity label colour.
  Color get separator => isDark ? const Color(0x4DEBEBF5) : const Color(0x4A3C3C43);

  /// One physical pixel.
  static double hairline(BuildContext context) => 1 / MediaQuery.devicePixelRatioOf(context);

  /// Soft shadow for **floating** surfaces only (menus, FAB, docks). Always
  /// black; none in dark mode, where depth comes from lighter surfaces.
  List<BoxShadow> get floating => isDark
      ? const <BoxShadow>[]
      : const [BoxShadow(color: Color(0x1A000000), offset: Offset(0, 6), blurRadius: 24)];
}

/// Continuous (squircle) corners.
abstract final class DsShape {
  static RoundedSuperellipseBorder rounded(double radius, {BorderSide side = BorderSide.none}) =>
      RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(radius), side: side);

  static RoundedSuperellipseBorder top(double radius) =>
      RoundedSuperellipseBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(radius)));

  /// Radii at or above this read as a capsule/circle, which Apple draws as an
  /// exact stadium, not a squircle.
  static const double pillRadius = 60;

  static bool isPill(BorderRadiusGeometry r) {
    if (r is! BorderRadius) return false;
    return r.topLeft.x >= pillRadius && r.bottomRight.x >= pillRadius;
  }

  /// Squircle, or a stadium when [borderRadius] is a pill.
  static ShapeBorder adaptive({
    required BorderRadiusGeometry borderRadius,
    BorderSide side = BorderSide.none,
  }) => isPill(borderRadius)
      ? StadiumBorder(side: side)
      : RoundedSuperellipseBorder(borderRadius: borderRadius, side: side);

  /// Concentric rule: inner radius = outer radius - the gap between them.
  static double concentric(double outer, double inset) => (outer - inset).clamp(0, outer);

  /// A solid fill with continuous corners; stands in for a `BoxDecoration`.
  static ShapeDecoration fill(
    Color color,
    double radius, {
    List<BoxShadow>? shadows,
    BorderSide side = BorderSide.none,
  }) => ShapeDecoration(
    color: color,
    shape: rounded(radius, side: side),
    shadows: shadows,
  );
}

/// Clips to continuous corners (or an exact capsule for pill radii).
class DsClip extends StatelessWidget {
  const DsClip({
    required this.borderRadius,
    this.clipBehavior = Clip.antiAlias,
    this.child,
    super.key,
  });

  final BorderRadiusGeometry borderRadius;
  final Clip clipBehavior;
  final Widget? child;

  @override
  Widget build(BuildContext context) => DsShape.isPill(borderRadius)
      ? ClipRRect(
          borderRadius: borderRadius as BorderRadius,
          clipBehavior: clipBehavior,
          child: child,
        )
      : ClipRSuperellipse(borderRadius: borderRadius, clipBehavior: clipBehavior, child: child);
}

/// Outline for text fields with continuous corners (a stadium for pills).
class DsInputBorder extends InputBorder {
  const DsInputBorder({
    super.borderSide = const BorderSide(),
    this.borderRadius = BorderRadius.zero,
  });

  final BorderRadiusGeometry borderRadius;

  ShapeBorder get _shape => DsShape.adaptive(borderRadius: borderRadius, side: borderSide);

  @override
  bool get isOutline => true;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(borderSide.width);

  @override
  DsInputBorder copyWith({BorderSide? borderSide, BorderRadiusGeometry? borderRadius}) =>
      DsInputBorder(
        borderSide: borderSide ?? this.borderSide,
        borderRadius: borderRadius ?? this.borderRadius,
      );

  @override
  ShapeBorder scale(double t) =>
      DsInputBorder(borderSide: borderSide.scale(t), borderRadius: borderRadius * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _shape.getInnerPath(rect, textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _shape.getOuterPath(rect, textDirection: textDirection);

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0.0,
    double gapPercentage = 0.0,
    TextDirection? textDirection,
  }) {
    if (borderSide.style == BorderStyle.none) return;
    _shape.paint(canvas, rect, textDirection: textDirection);
  }

  @override
  bool operator ==(Object other) =>
      other is DsInputBorder &&
      other.borderSide == borderSide &&
      other.borderRadius == borderRadius;

  @override
  int get hashCode => Object.hash(borderSide, borderRadius);
}
