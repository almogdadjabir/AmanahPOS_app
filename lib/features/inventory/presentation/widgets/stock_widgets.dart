import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/inventory/data/local/stock_list_store.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_format.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_row.dart';
import 'package:amana_pos/theme/app_spacing.dart';
import 'package:amana_pos/theme/app_text_styles.dart';
import 'package:amana_pos/theme/app_theme_colors.dart';
import 'package:amana_pos/widgets/pressable.dart';
import 'package:amana_pos/widgets/shimmer.dart';
import 'package:flutter/material.dart';

/// Fixed height of every stock row: the lists lay out in O(visible).
const double kStockRowExtent = 64;

/// Pill button of the Stock title row. [filled] is the one primary action.
class StockPill extends StatelessWidget {
  const StockPill({
    super.key,
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: AppDims.s4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: filled ? colors.primary : colors.primaryContainer,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: filled ? colors.onPrimary : colors.primary,
          ),
        ),
      ),
    );
  }
}

/// The state caption under the quantity and its colour.
(String, Color) stockCaption(BuildContext context, StockRow row) {
  final colors = context.appColors;
  final tr = context.tr;
  return switch (row.needs) {
    2 => (tr.skOut, colors.danger),
    1 => (tr.skLowMin(formatQty(row.min)), colors.warning),
    _ => (tr.skInStock, colors.textHint),
  };
}

/// One 64pt row: 36pt thumbnail, name, subtitle, big quantity at the end.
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
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
    final (cap, capColor) = stockCaption(context, row);
    final qtyColor = switch (row.needs) {
      2 => colors.danger,
      1 => colors.warning,
      _ => colors.textPrimary,
    };
    // The row is a fixed 64pt: the text stops growing before it overflows.
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
      ),
      child: Pressable(
        onTap: onTap,
        scale: 1,
        child: Container(
          height: kStockRowExtent,
          padding: const EdgeInsets.symmetric(horizontal: AppDims.s4),
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border(
              bottom: BorderSide(color: colors.border, width: 0.5),
            ),
          ),
          child: Row(
            children: [
              ProductThumb(product: row.product, size: 36, radius: 9),
              const SizedBox(width: AppDims.s3),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      productDisplayName(context, row.product),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyLarge!.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w500,
                        color: colors.textPrimary,
                      ),
                    ),
                    if (subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall!.copyWith(
                          fontSize: 13,
                          color: subtitleColor ?? colors.textHint,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppDims.s2),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    qty ?? formatQty(row.qty),
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: qtyColor,
                      fontFeatures: AppTextStyles.tabularFigures,
                    ),
                  ),
                  Text(
                    caption ?? cap,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 12,
                      color: captionColor ?? capColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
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
    final colors = context.appColors;
    return Container(
      height: kStockRowExtent,
      padding: const EdgeInsets.symmetric(horizontal: AppDims.s4),
      color: colors.surface,
      child: const AppSkeleton(
        child: Row(
          children: [
            Shimmer(width: 36, height: 36, radius: 9),
            SizedBox(width: AppDims.s3),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Shimmer(width: 140, height: 14, radius: 6),
                  SizedBox(height: 8),
                  Shimmer(width: 90, height: 11, radius: 6),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
