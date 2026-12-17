import 'package:amana_pos/utilities/currency_label.dart';
import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/dashboard/presentation/bloc/dashboard_summary_bloc.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/inventory_bloc.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/domain/product_profit.dart';
import 'package:amana_pos/features/products/presentation/bloc/product_bloc.dart';
import 'package:amana_pos/features/products/presentation/product_form_screen.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_details/product_stock_panel.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_format.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_row.dart';
import 'package:amana_pos/utilities/content_direction.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ProductDetailScreen extends StatefulWidget {
  final ProductData product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late final bool _isRestaurant;
  late final bool _canSeeCost;

  @override
  void initState() {
    super.initState();

    final permissions = context.read<AuthBloc>().state.permissions;
    _isRestaurant = permissions.isRestaurant;
    // Cost and profit: owner and manager only (never in the tree for a
    // cashier, not just hidden).
    _canSeeCost = permissions.canSeeCost;
    if (_isRestaurant) return;

    final inventoryBloc = context.read<InventoryBloc>();
    if (inventoryBloc.state.status == InventoryStatus.initial &&
        inventoryBloc.state.stockList.isEmpty) {
      inventoryBloc.add(const OnInventoryInitial());
    }
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    // Catalog writes are owner/manager only.
    final canEdit = context.select<AuthBloc, bool>(
      (b) => b.state.permissions.canEditCatalog,
    );

    return BlocSelector<ProductBloc, ProductState, ProductData?>(
      selector: (state) {
        for (final p in state.products) {
          if (p.id == widget.product.id) return p;
        }
        return null;
      },
      builder: (context, latest) {
        final product = latest ?? widget.product;

        return DsPage.pushed(
          title: tr.navProducts,
          trailing: canEdit
              ? DsButton.neutral(
                  key: const ValueKey('product-edit'),
                  label: tr.edit,
                  size: DsButtonSize.md,
                  onPressed: () => openProductForm(context, product: product),
                )
              : null,
          child: ListView(
            clipBehavior: Clip.none,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(
              ds.space.md,
              DsPage.contentTop(context) + ds.space.xs,
              ds.space.md,
              ds.space.xl + MediaQuery.viewPaddingOf(context).bottom,
            ),
            children: [
              _Hero(product: product),
              if (!_isRestaurant)
                product.trackInventory == false
                    ? const ProductStockNotTracked()
                    : ProductStockPanel(product: product),
              if (_canSeeCost) _CostAndProfit(product: product),
              _Details(product: product),
            ],
          ),
        );
      },
    );
  }
}

const double _heroThumb = 84;
const double _heroThumbRadius = 22;

class _Hero extends StatelessWidget {
  final ProductData product;

  const _Hero({required this.product});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final name = productDisplayName(context, product);
    final category = product.categoryName?.trim();
    final currency = context.select<DashboardSummaryBloc, String>(
      (b) => b.state.summary?.currency ?? 'SDG',
    );

    return Padding(
      padding: EdgeInsets.all(ds.space.xs2),
      child: Row(
        children: [
          ProductThumb(
            product: product,
            size: _heroThumb,
            radius: _heroThumbRadius,
          ),
          DsGap.h(ds.space.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Directionality(
                  textDirection: name.contentDirection,
                  child: DsText.title2(
                    name,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                DsGap.v(ds.space.xs2),
                DsText.subheadline(
                  (category != null && category.isNotEmpty)
                      ? category
                      : tr.noCategory,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  color: ds.color.globalForegroundSecondary,
                ),
                DsGap.v(ds.space.xs),
                DsAmount(
                  value: formatPrice(product.price),
                  unit: currencyLabel(context.tr, currency),
                  size: DsAmountSize.title3,
                  align: DsAmountAlign.start,
                  singleLine: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Details extends StatelessWidget {
  final ProductData product;

  const _Details({required this.product});

  String? _clean(String? v) {
    final t = v?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;

    final sku = _clean(product.sku);
    final barcode = _clean(product.barcode);
    final unit = _clean(product.unit);
    final desc = _clean(product.description);

    final rows = <Widget>[
      if (sku != null)
        DsFormRow(label: tr.fieldSku, child: DsRowValue(sku, isNumeric: true)),
      if (barcode != null)
        DsFormRow(
          label: tr.pfBarcode,
          child: DsRowValue(barcode, isNumeric: true),
        ),
      if (unit != null) DsFormRow(label: tr.pfUnit, child: DsRowValue(unit)),
      if (desc != null)
        Padding(
          padding: EdgeInsets.all(ds.space.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DsText.body(tr.fieldDescription),
              DsGap.v(ds.space.xs2),
              DsText.callout(desc, color: ds.color.globalForegroundSecondary),
            ],
          ),
        ),
    ];

    if (rows.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(top: ds.space.md),
      child: DsFormGroup(header: tr.pcDetails, children: rows),
    );
  }
}

/// Purchase cost against the selling price: expected profit of one unit,
/// margin (share of the price) and markup (share of the cost). Shown only
/// with a known cost; a selling price under the cost is called out.
class _CostAndProfit extends StatelessWidget {
  final ProductData product;

  const _CostAndProfit({required this.product});

  static String _pct(double v) => '${v.toStringAsFixed(1)}%';

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final profit = ProductProfit.of(
      cost: product.costPrice,
      price: product.price,
    );
    if (profit == null) return const SizedBox.shrink();

    final currency = context.select<DashboardSummaryBloc, String>(
      (b) => b.state.summary?.currency ?? 'SDG',
    );
    final unit = currencyLabel(tr, currency);
    final amount = formatPrice(profit.profit.abs().toStringAsFixed(2));
    final sign = profit.belowCost ? '-' : '';
    final negative = ds.color.systemNegativeForegroundPrimary;

    return Padding(
      padding: EdgeInsets.only(top: ds.space.md),
      child: DsFormGroup(
        header: tr.p3CostAndProfit,
        footer: tr.p3ProfitNote,
        children: [
          DsFormRow(
            label: tr.p3Cost,
            child: DsRowValue(
              '${formatPrice(product.costPrice)} $unit',
              isNumeric: true,
            ),
          ),
          // Manual or linked: the merchant must know why a price moves.
          DsFormRow(
            label: tr.p3Pricing,
            child: DsRowValue(
              product.fxLinked == true
                  ? tr.p3PricingLinked
                  : tr.p3PricingManual,
            ),
          ),
          if (product.fxLinked == true &&
              (product.costForeign?.trim().isNotEmpty ?? false))
            DsFormRow(
              label: tr.p3CostForeign,
              child: DsRowValue(product.costForeign!.trim(), isNumeric: true),
            ),
          DsFormRow(
            label: tr.p3ExpectedProfit,
            child: DsRowValue(
              '$sign$amount $unit',
              isNumeric: true,
              color: profit.belowCost ? negative : null,
            ),
          ),
          if (profit.marginPct != null)
            DsFormRow(
              label: tr.p3Margin,
              child: DsRowValue(_pct(profit.marginPct!), isNumeric: true),
            ),
          if (profit.markupPct != null)
            DsFormRow(
              label: tr.p3Markup,
              child: DsRowValue(_pct(profit.markupPct!), isNumeric: true),
            ),
          if (profit.belowCost)
            Padding(
              padding: EdgeInsets.all(ds.space.md),
              child: DsInlineAlert.warning(message: tr.p3BelowCost),
            ),
        ],
      ),
    );
  }
}
