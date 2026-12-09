import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/notification/data/models/notification_item.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:flutter/widgets.dart';

/// Icon and tone for a notification: success, warning, error, info or quiet.
class NotificationTone {
  final IconData icon;
  final DsBeautifulIconTone tone;

  const NotificationTone(this.icon, this.tone);
}

/// The kind that decides the icon: the language-independent `data.type`
/// first (low_stock, expiry_digest), then the broad `type`.
NotificationTone notificationTone(NotificationItem item) {
  final kind = (item.data['type'] ?? item.type).toString();
  switch (kind) {
    case 'low_stock':
    case 'stock':
      return const NotificationTone(
        PhosphorIconsRegular.package,
        DsBeautifulIconTone.warning,
      );
    case 'expiry_digest':
      return const NotificationTone(
        PhosphorIconsRegular.hourglass,
        DsBeautifulIconTone.negative,
      );
    case 'sale':
      return const NotificationTone(
        PhosphorIconsRegular.receipt,
        DsBeautifulIconTone.positive,
      );
    case 'subscription':
      return const NotificationTone(
        PhosphorIconsRegular.creditCard,
        DsBeautifulIconTone.brand,
      );
    case 'security':
      return const NotificationTone(
        PhosphorIconsRegular.shieldCheck,
        DsBeautifulIconTone.warning,
      );
    case 'system':
      return const NotificationTone(
        PhosphorIconsRegular.arrowsClockwise,
        DsBeautifulIconTone.info,
      );
    case 'success':
      return const NotificationTone(
        PhosphorIconsRegular.checkCircle,
        DsBeautifulIconTone.positive,
      );
    case 'warning':
      return const NotificationTone(
        PhosphorIconsRegular.warning,
        DsBeautifulIconTone.warning,
      );
    case 'error':
      return const NotificationTone(
        PhosphorIconsRegular.warning,
        DsBeautifulIconTone.negative,
      );
    default:
      return const NotificationTone(
        PhosphorIconsRegular.bell,
        DsBeautifulIconTone.brand,
      );
  }
}

/// Tinted icon tile used in the list and (large) on the detail page.
class NotificationTile extends StatelessWidget {
  final NotificationItem item;
  final bool large;

  const NotificationTile({super.key, required this.item, this.large = false});

  @override
  Widget build(BuildContext context) {
    final tone = notificationTone(item);
    return DsBeautifulIcon(
      tone.icon,
      tone: tone.tone,
      size: large ? DsBeautifulIconSize.lg : DsBeautifulIconSize.md,
    );
  }
}

/// One list row: unread dot in the leading gutter, tile, title and body, time
/// at the end. Unread rows can be swiped to mark them read.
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
    final ds = context.ds;
    final tr = context.tr;
    final title = item.title?.trim().isNotEmpty == true
        ? item.title!.trim()
        : tr.nfDetailTitle;
    final body = item.body?.trim() ?? '';
    final unread = !item.isRead;

    final row = DsListItem(
      onTap: onTap,
      crossAxisAlignment: CrossAxisAlignment.start,
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: ds.space.xs2,
        children: [
          Opacity(
            opacity: unread ? 1 : DsOpacity.o0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: ds.brand.brandForegroundPrimary,
                shape: BoxShape.circle,
              ),
              child: SizedBox.square(dimension: ds.space.xs),
            ),
          ),
          NotificationTile(item: item),
        ],
      ),
      trailing: item.createdAt == null
          ? null
          : DsText.caption1(
              saleWhen(context, item.createdAt!),
              color: ds.color.globalForegroundTertiary,
            ),
      child: DsListText.twoLine(
        title,
        twoLineType: DsListTextTwoLineType.labelText,
        subtitle: body.isEmpty ? null : body,
        titleMaxLines: 2,
        subtitleMaxLines: 2,
        state: unread
            ? DsListTextState.defaultState
            : DsListTextState.secondary,
      ),
    );

    if (!unread || onMarkRead == null) return row;
    return DsSwipeActions(
      actions: [
        DsSwipeAction(
          label: tr.nfRead,
          icon: PhosphorIconsRegular.check,
          tone: DsSwipeTone.brand,
          onPressed: onMarkRead!,
        ),
      ],
      child: row,
    );
  }
}
