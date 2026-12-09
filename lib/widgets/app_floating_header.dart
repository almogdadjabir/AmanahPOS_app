import 'package:amana_pos/theme/app_spacing.dart';
import 'package:flutter/material.dart';

/// Search field + chips row that hides when the list scrolls and comes back on
/// any scroll up. Use it as `SliverPersistentHeader(pinned: false,
/// floating: true, delegate: AppFloatingHeaderDelegate(...))`.
///
/// No snap configuration: snapping needs a vsync on the delegate.
class AppFloatingHeaderDelegate extends SliverPersistentHeaderDelegate {
  /// Search field (38) + gap + chip row (34) + bottom gap.
  static const double searchAndChips = 38 + AppDims.s3 + 34 + AppDims.s2;

  final Widget child;
  final Color background;
  final double extent;

  const AppFloatingHeaderDelegate({
    required this.child,
    required this.background,
    this.extent = searchAndChips,
  });

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => ColoredBox(color: background, child: child);

  @override
  bool shouldRebuild(covariant AppFloatingHeaderDelegate old) =>
      old.child != child ||
      old.background != background ||
      old.extent != extent;
}
