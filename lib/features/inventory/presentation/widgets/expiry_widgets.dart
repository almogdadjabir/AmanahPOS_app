import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/inventory/data/local/expiry_report_store.dart';
import 'package:amana_pos/features/inventory/presentation/widgets/stock_widgets.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_format.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_row.dart';
import 'package:amana_pos/theme/app_spacing.dart';
import 'package:amana_pos/theme/app_text_styles.dart';
import 'package:amana_pos/theme/app_theme_colors.dart';
import 'package:amana_pos/widgets/pressable.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

/// Whole money for display: `482,300`.
String expiryMoney(double v) => formatPrice(v.round().toString());

/// Whole days from [today] to the `yyyy-MM-dd` [date] (negative: past).
int daysUntil(String date, DateTime today) {
  final d = DateTime.tryParse(date);
  if (d == null) return 0;
  return DateTime(
    d.year,
    d.month,
    d.day,
  ).difference(DateTime(today.year, today.month, today.day)).inDays;
}

/// "Expired 3 days ago", "Expires today", "Expires in 4 days" and its colour.
(String, Color) expiryStatus(BuildContext context, int days) {
  final tr = context.tr;
  final colors = context.appColors;
  if (days < 0) return (tr.skExpired('${-days}'), colors.danger);
  if (days == 0) return (tr.skExpiresToday, colors.danger);
  return (tr.skExpiresIn('$days'), days < 7 ? colors.warning : colors.textHint);
}

String expiryShortDate(BuildContext context, String date) {
  final d = DateTime.tryParse(date);
  if (d == null) return date;
  return DateFormat.MMMd(Localizations.localeOf(context).toString()).format(d);
}

/// One 64pt batch row: thumbnail, name, status and date, then the quantity
/// with its cost (units only for people who may not see costs).
class ExpiryBatchTile extends StatelessWidget {
  const ExpiryBatchTile({
    super.key,
    required this.row,
    required this.today,
    required this.showCost,
    required this.currency,
    this.onTap,
  });

  final ExpiryBatchRow row;
  final DateTime today;
  final bool showCost;
  final String currency;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final tr = context.tr;
    final text = Theme.of(context).textTheme;
    final days = daysUntil(row.expiryDate, today);
    final (status, statusColor) = expiryStatus(context, days);
    final caption = showCost
        ? '${expiryMoney(row.cost)} $currency'
        : tr.xrUnitsWord;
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
                    Text(
                      '$status · ${expiryShortDate(context, row.expiryDate)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall!.copyWith(
                        fontSize: 13,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppDims.s2),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 120),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatQty(row.qty),
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                        fontFeatures: AppTextStyles.tabularFigures,
                      ),
                    ),
                    Text(
                      caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: showCost ? TextDirection.ltr : null,
                      style: TextStyle(fontSize: 12, color: colors.textHint),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Placeholder while a page loads.
class ExpirySkeletonRow extends StatelessWidget {
  const ExpirySkeletonRow({super.key});

  @override
  Widget build(BuildContext context) => const StockSkeletonRow();
}
