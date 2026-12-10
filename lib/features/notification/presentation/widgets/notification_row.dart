import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/widgets/page_kit.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/features/notification/data/models/notification_item.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// Where the text of a row starts: the gutter that holds the unread dot.
const double notificationTextStart = 28;

/// "09:12" today and yesterday (the group says which), "3 Dec" before that.
String notificationTime(BuildContext context, DateTime date) {
  final clock = getIt<BusinessClock>();
  if (clock.daysAgo(date) <= 1) return saleTime(date);
  final wall = clock.toBusinessWallTime(date);
  final locale = Localizations.localeOf(context).toLanguageTag();
  final thisYear = clock.toBusinessWallTime(DateTime.now()).year;
  return wall.year == thisYear
      ? DateFormat.MMMd(locale).format(wall)
      : DateFormat.yMMMd(locale).format(wall);
}

/// One list row, as in Mail: words only, a small dot while unread. Unread
/// rows can be swiped to mark them read.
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
    final grey = ds.color.globalForegroundSecondary;
    final ink = ds.color.globalForegroundPrimary;

    final row = DsPressable(
      onPressed: onTap,
      child: Semantics(
        value: unread ? tr.nfUnread : null,
        child: Container(
          color: ds.color.globalBackgroundElevated,
          padding: EdgeInsetsDirectional.only(
            top: ds.space(12),
            bottom: ds.space(12),
            end: ds.space(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: ds.space(notificationTextStart),
                    child: unread
                        ? Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Padding(
                              padding: EdgeInsetsDirectional.only(
                                start: ds.space(10),
                              ),
                              child: DecoratedBox(
                                key: ValueKey('nf-dot-${item.id}'),
                                decoration: BoxDecoration(
                                  color: ds.brand.brandForegroundPrimary,
                                  shape: BoxShape.circle,
                                ),
                                child: SizedBox.square(dimension: ds.space(8)),
                              ),
                            ),
                          )
                        : null,
                  ),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      spacing: ds.space(8),
                      children: [
                        Expanded(
                          child: KitText(
                            title,
                            size: 16,
                            weight: unread ? 600 : 400,
                            maxLines: 2,
                            // A read title sits between ink and grey.
                            color: unread ? ink : Color.lerp(ink, grey, .54),
                          ),
                        ),
                        if (item.createdAt != null)
                          KitText(
                            notificationTime(context, item.createdAt!),
                            size: 13,
                            color: grey,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (body.isNotEmpty)
                Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: ds.space(notificationTextStart),
                    top: ds.space(3),
                  ),
                  child: KitText(
                    body,
                    size: 14,
                    maxLines: 4,
                    color: unread ? ink : grey,
                  ),
                ),
            ],
          ),
        ),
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
