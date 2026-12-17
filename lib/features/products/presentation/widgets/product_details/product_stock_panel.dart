import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/shop_scope.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/features/inventory/data/local/expiry_report_store.dart';
import 'package:amana_pos/features/inventory/data/models/responses/stock_response_dto.dart';
import 'package:amana_pos/features/inventory/presentation/widgets/expiry_widgets.dart';
import 'package:amana_pos/features/inventory/presentation/widgets/product_batches.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/inventory_bloc.dart';
import 'package:amana_pos/features/inventory/presentation/expiry_batches_screen.dart'
    show currentShopId;
import 'package:amana_pos/features/inventory/presentation/update_stock_screen.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_format.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Per-shop stock rows for one product from the inventory list.
List<StockData> productStockRows(List<StockData> list, ProductData product) {
  final id = product.id;
  if (id != null) return list.where((s) => s.product == id).toList();

  final name = product.name?.trim().toLowerCase();
  if (name == null || name.isEmpty) return const [];
  return list
      .where((s) => s.productName?.trim().toLowerCase() == name)
      .toList();
}

/// Stock card: total, status badge, per-shop rows, one Update stock action.
class ProductStockPanel extends StatelessWidget {
  final ProductData product;

  const ProductStockPanel({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    // One branch: the total already says it all, no per-branch rows.
    final multiShop = hasMultipleShops(context);

    Widget card(List<ExpiryBatchRow> batches) =>
        BlocBuilder<InventoryBloc, InventoryState>(
          buildWhen: (p, c) =>
              p.stockList != c.stockList || p.status != c.status,
          builder: (context, state) {
            final loading =
                (state.status == InventoryStatus.initial ||
                    state.status == InventoryStatus.loading) &&
                state.stockList.isEmpty;
            final rows = productStockRows(state.stockList, product);

            final total =
                product.stockLevel ??
                rows.fold<double>(0, (sum, r) => sum + r.qty);
            final level = productStockLevel(
              product.copyWith(stockLevel: total),
              isRestaurant: false,
            );

            final unit = (product.unit?.trim().isNotEmpty ?? false)
                ? product.unit!.trim()
                : tr.pcUnitsShort;

            return DsFormGroup(
              header: tr.stock,
              children: [
                Padding(
                  padding: EdgeInsets.all(ds.space.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DsAmount(
                        value: formatQty(total),
                        unit: unit,
                        size: DsAmountSize.title1,
                        align: DsAmountAlign.start,
                        singleLine: true,
                      ),
                      DsGap.v(ds.space.xs),
                      _StatusBadge(level: level, qty: formatQty(total)),
                    ],
                  ),
                ),
                if (loading)
                  Padding(
                    padding: EdgeInsets.all(ds.space.md),
                    child: DsSkeletonScope(
                      child: Column(
                        children: [
                          DsSkeleton(height: ds.space(18)),
                          DsGap.v(ds.space.md),
                          DsSkeleton(height: ds.space(18)),
                        ],
                      ),
                    ),
                  )
                else if (rows.isEmpty)
                  DsFormRow(
                    child: DsText.body(
                      tr.pcNoStockYet,
                      color: ds.color.globalForegroundTertiary,
                    ),
                  )
                else if (multiShop)
                  for (final row in rows)
                    DsFormRow(
                      label: row.shopName ?? tr.shop,
                      labelWidth: 0,
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: Directionality(
                          textDirection: TextDirection.ltr,
                          child: DsText.body(
                            formatQty(row.qty),
                            color: (row.isOutOfStock ?? false)
                                ? ds.color.systemNegativeForegroundPrimary
                                : (row.isLowStock ?? false)
                                ? ds.color.systemWarningForegroundPrimary
                                : ds.color.globalForegroundSecondary,
                          ),
                        ),
                      ),
                    ),
                if (batches.isNotEmpty) _batchesRow(context, batches),
              ],
            );
          },
        );

    // Batches of the shop being worked in: how many, and which first.
    return ProductShelf(
      shopId: currentShopId(context),
      productId: product.id,
      builder: (context, batches) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DsGap.v(ds.space.md),
          card(batches),
          // Below the card, not a row in it: a button takes no hairline.
          DsGap.v(ds.space.sm),
          DsButton.secondary(
            icon: PhosphorIconsRegular.package,
            label: tr.pcUpdateStock,
            onPressed: () => openUpdateStock(context, product: product),
          ),
          if (batches.isNotEmpty) ...[
            BatchHeader(tr.pcBatchesTitle, note: tr.usOldestFirst),
            BatchCard.of(context, batches),
          ],
        ],
      ),
    );
  }

  Widget _batchesRow(BuildContext context, List<ExpiryBatchRow> batches) {
    final tr = context.tr;
    final ds = context.ds;
    final today = businessWallNow();
    final expired = batches
        .where((b) => daysUntil(b.expiryDate, today) < 0)
        .fold<double>(0, (a, b) => a + b.qty);
    return DsFormRow(
      label: tr.xrBatchesCount(batches.length),
      labelWidth: 0,
      hasChevron: true,
      onTap: () => Navigator.of(context).pushNamed(
        RouteStrings.expiryAlertsScreen,
        arguments: {
          'product_id': product.id,
          'product_name': productDisplayName(context, product),
        },
      ),
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: DsText.footnote(
          expired > 0
              ? tr.pcExpiredUnits(formatQty(expired))
              : tr.pcSoonest(
                  expiryShortDate(context, batches.first.expiryDate),
                ),
          color: expired > 0
              ? ds.color.systemNegativeForegroundPrimary
              : ds.color.globalForegroundSecondary,
        ),
      ),
    );
  }
}

/// Shown instead of the stock card when the product does not track stock.
class ProductStockNotTracked extends StatelessWidget {
  const ProductStockNotTracked({super.key});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;

    return Padding(
      padding: EdgeInsets.only(top: ds.space.md),
      child: DsFormGroup(
        header: tr.stock,
        children: [
          Padding(
            padding: EdgeInsets.all(ds.space.md),
            child: DsText.callout(
              tr.pcStockNotTracked,
              color: ds.color.globalForegroundSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final ProductStockLevel level;
  final String qty;

  const _StatusBadge({required this.level, required this.qty});

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;

    final (type, text) = switch (level) {
      ProductStockLevel.out => (DsBadgeType.negative, tr.pcOutOfStock),
      ProductStockLevel.low => (DsBadgeType.warning, tr.pcLeft(qty)),
      _ => (DsBadgeType.positive, tr.pcInStock(qty)),
    };

    return DsBadge.text(text, type: type);
  }
}
