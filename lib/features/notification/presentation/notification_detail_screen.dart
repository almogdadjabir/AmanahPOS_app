import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/features/notification/data/models/notification_item.dart';
import 'package:amana_pos/features/notification/domain/notification_link.dart';
import 'package:amana_pos/features/notification/presentation/widgets/notification_tile.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageRoute;
import 'package:flutter/widgets.dart';

/// One notification as its own page: icon, title, when, message, and one
/// button when the notification points somewhere.
class NotificationDetailScreen extends StatelessWidget {
  final NotificationItem item;

  const NotificationDetailScreen({super.key, required this.item});

  /// Pushed like any iOS page: slides in, edge swipe goes back.
  static Future<void> open(BuildContext context, NotificationItem item) {
    return Navigator.of(context).push<void>(
      CupertinoPageRoute<void>(
        builder: (_) => NotificationDetailScreen(item: item),
      ),
    );
  }

  String _actionLabel(BuildContext context, NotificationLink link) {
    final tr = context.tr;
    switch (link.route) {
      case RouteStrings.expiryAlertsScreen:
        return tr.nfReviewExpiring;
      case RouteStrings.productScreen:
        return tr.nfOpenProduct;
      default:
        return tr.nfOpen;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final title = item.title?.trim().isNotEmpty == true
        ? item.title!.trim()
        : tr.nfDetailTitle;
    final body = item.body?.trim() ?? '';
    final link = NotificationLink.fromData(item.data, type: item.type);

    return DsPage.pushed(
      title: tr.nfTitle,
      dock: link == null
          ? null
          : DsDock(
              child: DsButton.primary(
                label: _actionLabel(context, link),
                onPressed: () => Navigator.of(
                  context,
                ).pushNamed(link.route, arguments: link.arguments),
              ),
            ),
      child: Builder(
        builder: (context) => ListView(
          clipBehavior: Clip.none,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: EdgeInsets.fromLTRB(
            ds.space.md,
            DsPage.contentTop(context) + ds.space.md,
            ds.space.md,
            ds.space.md + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            Center(child: NotificationTile(item: item, large: true)),
            DsGap.v(ds.space.sm),
            DsText.title2(title, align: TextAlign.center),
            if (item.createdAt != null) ...[
              DsGap.v(ds.space.xs2),
              DsText.footnote(
                saleWhen(context, item.createdAt!),
                align: TextAlign.center,
                color: ds.color.globalForegroundTertiary,
              ),
            ],
            if (body.isNotEmpty) ...[
              DsGap.v(ds.space.sm),
              DsText.body(
                body,
                align: TextAlign.center,
                color: ds.color.globalForegroundSecondary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
