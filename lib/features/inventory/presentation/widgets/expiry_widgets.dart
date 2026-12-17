import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/inventory/data/local/expiry_report_store.dart';
import 'package:amana_pos/features/inventory/presentation/widgets/stock_widgets.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_format.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_row.dart';
import 'package:flutter/widgets.dart';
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
  final c = context.ds.color;
  final danger = c.systemNegativeForegroundPrimary;
  if (days < 0) return (tr.exExpiredAgo(-days), danger);
  if (days == 0) return (tr.skExpiresToday, danger);
  return (
    tr.skExpiresIn(days),
    days < 7 ? c.systemWarningForegroundPrimary : c.globalForegroundTertiary,
  );
}

String expiryShortDate(BuildContext context, String date) {
  final d = DateTime.tryParse(date);
  if (d == null) return date;
  return DateFormat.MMMd(Localizations.localeOf(context).toString()).format(d);
}

/// One fixed-height batch row: thumbnail, name, status and date, then the
/// quantity with its cost (units only for people who may not see costs).
class ExpiryBatchTile extends StatelessWidget {
  const ExpiryBatchTile({
    super.key,
    required this.row,
    required this.today,
    required this.showCost,
    required this.currency,
    this.onTap,
    this.action,
  });

  /// A button after the quantity.
  final Widget? action;

  final ExpiryBatchRow row;
  final DateTime today;
  final bool showCost;
  final String currency;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final days = daysUntil(row.expiryDate, today);
    final (status, statusColor) = expiryStatus(context, days);
    final caption = showCost
        ? '${expiryMoney(row.cost)} $currency'
        : tr.xrUnitsWord;
    return DsPressable(
      onPressed: onTap,
      child: Container(
        height: stockRowExtent(context),
        padding: EdgeInsets.symmetric(horizontal: ds.space.md),
        // Opaque for the swipe actions; the list draws corners and dividers.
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
                  Row(
                    spacing: ds.space.xs,
                    children: [
                      Flexible(
                        flex: 3,
                        child: DsText.body(
                          productDisplayName(context, row.product),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  DsText.footnote(
                    // With a button beside it there is room for one of the two.
                    // Identity first: it tells two lines of one name apart.
                    [
                      ?productIdentity(row.product),
                      status,
                      if (action == null)
                        expiryShortDate(context, row.expiryDate),
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    color: statusColor,
                  ),
                ],
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: ds.space(120)),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: DsText.title3(
                      formatQtyUnit(context, row.qty, row.product.unit),
                    ),
                  ),
                  DsText.caption1(
                    caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    color: ds.color.globalForegroundTertiary,
                  ),
                ],
              ),
            ),
            ?action,
          ],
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
