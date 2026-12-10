import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/widgets/page_kit.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/core/offline/data/offline_local_cache.dart';
import 'package:amana_pos/features/notification/data/models/notification_item.dart';
import 'package:amana_pos/features/notification/domain/notification_link.dart';
import 'package:amana_pos/features/notification/presentation/open_notification_link.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageRoute;
import 'package:flutter/widgets.dart';

/// The message: title, when and text, with one button when it is about
/// something the person can go to.
class NotificationDetailScreen extends StatefulWidget {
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

  @override
  State<NotificationDetailScreen> createState() =>
      _NotificationDetailScreenState();
}

class _NotificationDetailScreenState extends State<NotificationDetailScreen> {
  late final NotificationLink? _link = NotificationLink.fromData(
    widget.item.data,
  );
  ProductData? _product;

  bool get _isProduct => _link?.route == RouteStrings.productDetailScreen;

  @override
  void initState() {
    super.initState();
    if (_isProduct) _findProduct();
  }

  /// The button only shows for a product that is on this phone.
  Future<void> _findProduct() async {
    try {
      final product = await getIt<OfflineLocalCache>().getProduct(
        _link!.arguments!['product_id'] as String,
      );
      if (mounted) setState(() => _product = product);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final link = _link;
    final canOpen = link != null && (!_isProduct || _product != null);
    final ds = context.ds;
    final tr = context.tr;
    final title = item.title?.trim().isNotEmpty == true
        ? item.title!.trim()
        : tr.nfDetailTitle;
    final body = item.body?.trim() ?? '';

    return DsPage.pushed(
      title: tr.nfTitle,
      dock: !canOpen
          ? null
          : DsDock(
              child: DsButton.primary(
                label: _isProduct ? tr.nfOpenProduct : tr.nfReviewExpiring,
                onPressed: () => openNotificationLink(
                  Navigator.of(context),
                  link,
                  findProduct: (_) async => _product,
                ),
              ),
            ),
      child: Builder(
        builder: (context) => ListView(
          clipBehavior: Clip.none,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: EdgeInsets.fromLTRB(
            ds.space(20),
            DsPage.contentTop(context) + ds.space(8),
            ds.space(20),
            ds.space.md + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            Text(
              title,
              style: KitText.style(
                context,
                size: 28,
                weight: 700,
              ).copyWith(height: 1.2),
            ),
            if (item.createdAt != null) ...[
              DsGap.v(ds.space(6)),
              KitText(
                saleWhen(context, item.createdAt!),
                size: 15,
                color: ds.color.globalForegroundSecondary,
              ),
            ],
            if (body.isNotEmpty) ...[
              DsGap.v(ds.space(16)),
              Text(
                body,
                style: KitText.style(context, size: 17).copyWith(height: 1.5),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
