import 'dart:math' as math;

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/inventory/data/local/stock_list_store.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_format.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_row.dart';
import 'package:flutter/widgets.dart';

/// Design-frame height of a stock row at normal text size.
const double _rowExtent = 64;

/// The one height of every stock row (the lists lay out in O(visible)). It
/// grows when large text needs more room than the design height gives.
double stockRowExtent(BuildContext context) {
  final ds = context.ds;
  final scaler = MediaQuery.textScalerOf(context);
  double line(TextStyle s) => scaler.scale(s.fontSize!) * (s.height ?? 1.3);
  // The taller of the two columns: name over subtitle, quantity over caption.
  final start = line(ds.text.body) + line(ds.text.footnote);
  final end = line(ds.text.title3) + line(ds.text.caption1);
  return math.max(ds.space(_rowExtent), math.max(start, end) + ds.space.sm);
}

/// The state caption under the quantity and its colour.
(String, Color) stockCaption(BuildContext context, StockRow row) {
  final c = context.ds.color;
  final tr = context.tr;
  if (row.isNegative) {
    return (tr.skNegative, c.systemNegativeForegroundPrimary);
  }
  return switch (row.needs) {
    2 => (tr.skOut, c.systemNegativeForegroundPrimary),
    1 => (tr.skLowMin(formatQty(row.min)), c.systemWarningForegroundPrimary),
    _ => (tr.skInStock, c.globalForegroundTertiary),
  };
}

/// One fixed-height row: thumbnail, name, subtitle, big quantity at the end.
class StockRowTile extends StatelessWidget {
  const StockRowTile({
    super.key,
    required this.row,
    required this.subtitle,
    this.subtitleColor,
    this.qty,
    this.caption,
    this.captionColor,
    this.onTap,
  });

  final StockRow row;
  final String subtitle;
  final Color? subtitleColor;

  /// Overrides the shown quantity (a batch quantity).
  final String? qty;
  final String? caption;
  final Color? captionColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final (cap, capColor) = stockCaption(context, row);
    final qtyColor = switch (row.needs) {
      2 => ds.color.systemNegativeForegroundPrimary,
      1 => ds.color.systemWarningForegroundPrimary,
      _ => ds.color.globalForegroundPrimary,
    };
    return DsPressable(
      onPressed: onTap,
      child: Container(
        height: stockRowExtent(context),
        padding: EdgeInsets.symmetric(horizontal: ds.space.md),
        // Opaque: the swipe actions sit behind the row. The list around it
        // draws the card corners and the dividers.
        color: ds.color.globalBackgroundElevated,
        child: Row(
          spacing: ds.space.sm,
          children: [
            ProductThumb(
              product: row.product,
              size: ds.space(36),
              radius: ds.radius.sm,
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DsText.body(
                    productDisplayName(context, row.product),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle.isNotEmpty)
                    DsText.footnote(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      color: subtitleColor ?? ds.color.globalForegroundTertiary,
                    ),
                ],
              ),
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: DsText.title3(
                    qty ?? formatQtyUnit(context, row.qty, row.product.unit),
                    color: qtyColor,
                  ),
                ),
                DsText.caption1(
                  caption ?? cap,
                  maxLines: 1,
                  color: captionColor ?? capColor,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Placeholder while a page loads or after it was evicted.
class StockSkeletonRow extends StatelessWidget {
  const StockSkeletonRow({super.key});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Container(
      height: stockRowExtent(context),
      padding: EdgeInsets.symmetric(horizontal: ds.space.md),
      color: ds.color.globalBackgroundElevated,
      child: DsSkeletonScope(
        child: Row(
          spacing: ds.space.sm,
          children: [
            DsSkeleton(width: 36, height: 36, radius: ds.radius.sm),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: ds.space.xs,
                children: const [
                  DsSkeleton.line(width: 140),
                  DsSkeleton.line(width: 90, height: 11),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
