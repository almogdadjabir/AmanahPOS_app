import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/notification/data/models/notification_item.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:amana_pos/theme/app_spacing.dart';
import 'package:amana_pos/theme/app_theme_colors.dart';
import 'package:amana_pos/theme/phosphor_icons.dart';
import 'package:amana_pos/widgets/app_swipe_actions.dart';
import 'package:amana_pos/widgets/pressable.dart';
import 'package:flutter/material.dart';

/// Icon and tint for a notification: success, warning, error, info or quiet.
class NotificationTone {
  final IconData icon;
  final Color fill;
  final Color ink;

  const NotificationTone(this.icon, this.fill, this.ink);
}

/// The kind that decides the icon: the language-independent `data.type`
/// first (low_stock, expiry_digest), then the broad `type`.
NotificationTone notificationTone(
  AppThemeColors colors,
  NotificationItem item,
) {
  final kind = (item.data['type'] ?? item.type).toString();
  switch (kind) {
    case 'low_stock':
    case 'stock':
      return NotificationTone(
        PhosphorIconsRegular.package,
        colors.warningContainer,
        colors.warning,
      );
    case 'expiry_digest':
      return NotificationTone(
        PhosphorIconsRegular.hourglass,
        colors.dangerContainer,
        colors.danger,
      );
    case 'sale':
      return NotificationTone(
        PhosphorIconsRegular.receipt,
        colors.successContainer,
        colors.success,
      );
    case 'subscription':
      return NotificationTone(
        PhosphorIconsRegular.creditCard,
        colors.primaryContainer,
        colors.primary,
      );
    case 'security':
      return NotificationTone(
        PhosphorIconsRegular.shieldCheck,
        colors.warningContainer,
        colors.warning,
      );
    case 'system':
      return NotificationTone(
        PhosphorIconsRegular.arrowsClockwise,
        colors.surfaceSoft,
        colors.textSecondary,
      );
    case 'success':
      return NotificationTone(
        PhosphorIconsRegular.checkCircle,
        colors.successContainer,
        colors.success,
      );
    case 'warning':
      return NotificationTone(
        PhosphorIconsRegular.warning,
        colors.warningContainer,
        colors.warning,
      );
    case 'error':
      return NotificationTone(
        PhosphorIconsRegular.warning,
        colors.dangerContainer,
        colors.danger,
      );
    default:
      return NotificationTone(
        PhosphorIconsRegular.bell,
        colors.primaryContainer,
        colors.primary,
      );
  }
}

/// App-icon shaped tinted tile used in the list and on the detail page.
class NotificationTile extends StatelessWidget {
  final NotificationItem item;
  final double size;

  const NotificationTile({super.key, required this.item, this.size = 40});

  @override
  Widget build(BuildContext context) {
    final tone = notificationTone(context.appColors, item);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tone.fill,
        borderRadius: BorderRadius.circular(size * 0.25),
      ),
      child: Icon(tone.icon, size: size * 0.5, color: tone.ink),
    );
  }
}

/// Width of the unread-dot gutter plus the tile, where separators start.
const double kNotificationTextInset = 28 + 40 + AppDims.s3;

/// One flat, full-width row: unread dot in the leading gutter, tile, title
/// with the time beside it, two lines of body. Unread rows can be swiped to
/// mark them read.
class NotificationRow extends StatelessWidget {
  final NotificationItem item;
  final VoidCallback onTap;
  final VoidCallback? onMarkRead;

  const NotificationRow({
    super.key,
    required this.item,
    required this.onTap,
    this.onMarkRead,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
    final tr = context.tr;
    final title = item.title?.trim().isNotEmpty == true
        ? item.title!.trim()
        : tr.nfDetailTitle;
    final body = item.body?.trim() ?? '';
    final unread = !item.isRead;

    final row = Pressable(
      onTap: onTap,
      scale: 1,
      child: ColoredBox(
        color: colors.background,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(28, 11, 16, 11),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NotificationTile(item: item),
                  const SizedBox(width: AppDims.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodyLarge!.copyWith(
                                  fontSize: 16,
                                  height: 21 / 16,
                                  fontWeight: unread
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: colors.textPrimary,
                                ),
                              ),
                            ),
                            if (item.createdAt != null) ...[
                              const SizedBox(width: 8),
                              Text(
                                saleWhen(context, item.createdAt!),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colors.textHint,
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (body.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 1),
                            child: Text(
                              body,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall!.copyWith(
                                fontSize: 14,
                                height: 19 / 14,
                                color: colors.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              PositionedDirectional(
                start: -18,
                top: 11,
                child: AnimatedScale(
                  scale: unread ? 1 : 0,
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutBack,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const SizedBox(width: 9, height: 9),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!unread || onMarkRead == null) return row;
    return AppSwipeActions(
      actions: [
        AppSwipeAction(
          label: tr.nfRead,
          icon: PhosphorIconsRegular.check,
          color: colors.primary,
          onTap: onMarkRead!,
        ),
      ],
      child: row,
    );
  }
}
