import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/widgets.dart';

extension LayoutMetrics on BuildContext {
  EdgeInsets get pagePadding => EdgeInsets.all(
    MediaQuery.sizeOf(this).width >= DsMetrics.maxContentWidth
        ? ds.space.xl
        : ds.space.md,
  );

  double get maxContentWidth => DsMetrics.maxContentWidth;

  int gridColumnsFor(double maxWidth, {double tile = 180}) =>
      (maxWidth / tile).floor().clamp(2, 8);
}
