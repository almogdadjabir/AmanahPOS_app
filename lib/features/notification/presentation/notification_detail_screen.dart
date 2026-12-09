import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/features/notification/data/models/notification_item.dart';
import 'package:amana_pos/features/notification/domain/notification_link.dart';
import 'package:amana_pos/features/notification/presentation/widgets/notification_tile.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_detail/sale_detail_parts.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:amana_pos/theme/app_spacing.dart';
import 'package:amana_pos/theme/app_theme_colors.dart';
import 'package:amana_pos/theme/phosphor_icons.dart';
import 'package:amana_pos/widgets/app_button.dart';
import 'package:amana_pos/widgets/app_nav_bar_overlay.dart';
import 'package:amana_pos/widgets/directional_icon.dart';
import 'package:amana_pos/widgets/pressable.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageRoute;
import 'package:flutter/material.dart';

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

  String? _actionLabel(BuildContext context, NotificationLink link) {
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
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
    final tr = context.tr;
    final title = item.title?.trim().isNotEmpty == true
        ? item.title!.trim()
        : tr.nfDetailTitle;
    final body = item.body?.trim() ?? '';
    final link = NotificationLink.fromData(item.data, type: item.type);

    return Scaffold(
      backgroundColor: colors.background,
      body: AppNavBarOverlay(
        navBar: SizedBox(
          height: 44,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Pressable(
              onTap: () => Navigator.of(context).maybePop(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DirectionalIcon(
                      icon: PhosphorIconsRegular.caretLeft,
                      size: 24,
                      color: colors.primary,
                    ),
                    Text(
                      tr.nfTitle,
                      style: TextStyle(fontSize: 17, color: colors.primary),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: NavBarScrollInset(
                child: ListView(
                  clipBehavior: Clip.none,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(
                    AppDims.s4,
                    16,
                    AppDims.s4,
                    AppDims.s4,
                  ),
                  children: [
                    Center(child: NotificationTile(item: item, size: 64)),
                    const SizedBox(height: 14),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: text.titleLarge!.copyWith(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                    if (item.createdAt != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          saleWhen(context, item.createdAt!),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: colors.textHint,
                          ),
                        ),
                      ),
                    if (body.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Text(
                          body,
                          textAlign: TextAlign.center,
                          style: text.bodyMedium!.copyWith(
                            fontSize: 16,
                            height: 23 / 16,
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (link != null)
              SaleDock(
                child: AppButton.wide(
                  label: _actionLabel(context, link)!,
                  onPressed: () => Navigator.of(
                    context,
                  ).pushNamed(link.route, arguments: link.arguments),
                ),
              )
            else
              SizedBox(height: MediaQuery.viewPaddingOf(context).bottom),
          ],
        ),
      ),
    );
  }
}
