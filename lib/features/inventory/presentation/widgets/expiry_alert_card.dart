import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/inventory/data/models/responses/expiry_alert_response_dto.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

class ExpiryAlertCard extends StatelessWidget {
  final ExpiryAlertData item;

  const ExpiryAlertCard({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final expired = item.isExpiredSafe;
    final statusColor = expired
        ? ds.color.systemNegativeForegroundPrimary
        : ds.color.systemWarningForegroundPrimary;
    final shop = item.shopName?.trim();

    return DsSurface(
      level: DsSurfaceLevel.elevated,
      padding: EdgeInsets.all(ds.space.md),
      radius: DsRadius.xl,
      child: Row(
        spacing: ds.space.sm,
        children: [
          DsBeautifulIcon(
            expired
                ? PhosphorIconsRegular.warningCircle
                : PhosphorIconsRegular.warning,
            tone: expired
                ? DsBeautifulIconTone.negative
                : DsBeautifulIconTone.warning,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: ds.space.xs2,
              children: [
                DsText.headline(
                  item.productName ?? tr.product,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (shop != null && shop.isNotEmpty)
                  Row(
                    spacing: ds.space.xs2,
                    children: [
                      DsIcon(
                        PhosphorIconsRegular.storefront,
                        size: ds.space(15),
                        color: ds.color.globalForegroundTertiary,
                      ),
                      Expanded(
                        child: DsText.footnote(
                          shop,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          color: ds.color.globalForegroundSecondary,
                        ),
                      ),
                    ],
                  ),
                DsText.footnote(
                  _expiryLabel(context),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  color: statusColor,
                ),
                DsBadge.textBasic(
                  expired ? tr.invExpiryExpired : tr.invExpiryExpiringSoon,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              DsText.title3(_formatQty(item.qty), color: statusColor),
              DsText.footnote(tr.qty, color: ds.color.globalForegroundTertiary),
            ],
          ),
        ],
      ),
    );
  }

  String _expiryLabel(BuildContext context) {
    final tr = context.tr;
    final date = item.parsedExpiryDate;
    if (date == null) return item.expiryDate ?? '';

    final formatted = DateFormat('dd MMM yyyy').format(date);
    final days = item.calculatedExpiresInDays;

    if (days == null) return formatted;
    if (days < 0) return '$formatted · ${tr.exExpiredAgo(-days)}';
    if (days == 0) return '$formatted · ${tr.exToday}';
    return '$formatted · ${tr.exInDays(days)}';
  }

  String _formatQty(double value) {
    if (value % 1 == 0) return value.toInt().toString();
    return value.toStringAsFixed(2);
  }
}
