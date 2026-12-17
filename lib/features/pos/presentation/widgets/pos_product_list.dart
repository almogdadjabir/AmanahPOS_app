import 'package:amana_pos/utilities/currency_label.dart';
import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/features/pos/data/model/pos_cart_item.dart';
import 'package:amana_pos/features/pos/presentation/widgets/loose_format.dart';
import 'package:amana_pos/features/pos/presentation/widgets/loose_sale_sheet.dart';
import 'package:amana_pos/features/settings/domain/loose_sales_setting.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/offline/presentation/widgets/offline_cached_image.dart';
import 'package:amana_pos/features/dashboard/presentation/bloc/dashboard_summary_bloc.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Inset grouped product list for the mobile Sell screen.
class PosProductList extends StatelessWidget {
  final List<ProductData> products;

  const PosProductList({super.key, required this.products});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final isRestaurant = context
        .read<AuthBloc>()
        .state
        .permissions
        .isRestaurant;
    final currency = context.select<DashboardSummaryBloc, String>(
      (bloc) => bloc.state.summary?.currency ?? '',
    );

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsetsDirectional.fromSTEB(
        ds.space.md,
        0,
        ds.space.md,
        ds.space.xl,
      ),
      itemCount: products.length,
      itemBuilder: (_, index) => _RowShell(
        isFirst: index == 0,
        isLast: index == products.length - 1,
        child: _PosProductRow(
          product: products[index],
          isRestaurant: isRestaurant,
          currency: currency,
          showSeparator: index > 0,
        ),
      ),
    );
  }
}

class _RowShell extends StatelessWidget {
  final bool isFirst;
  final bool isLast;
  final Widget child;

  const _RowShell({
    required this.isFirst,
    required this.isLast,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final radius = Radius.circular(ds.radius.xl);

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: ds.color.globalBackgroundElevated,
        shape: DsShape.adaptive(
          borderRadius: BorderRadius.vertical(
            top: isFirst ? radius : Radius.zero,
            bottom: isLast ? radius : Radius.zero,
          ),
        ),
      ),
      child: child,
    );
  }
}

class _PosProductRow extends StatelessWidget {
  static const double _thumb = 40;

  final ProductData product;
  final bool isRestaurant;
  final String currency;
  final bool showSeparator;

  const _PosProductRow({
    required this.product,
    required this.isRestaurant,
    required this.currency,
    required this.showSeparator,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;

    final stock = product.stockLevel ?? 0;
    final trackInventory = !isRestaurant && (product.trackInventory ?? true);
    final isOut = trackInventory && stock <= 0;
    final isLow = trackInventory && stock > 0 && stock <= 5;

    final stockLabel = !trackInventory
        ? null
        : isOut
        ? tr.posRowOutOfStock
        : isLow
        ? tr.posRowLowStock(_formatStock(stock))
        : tr.posRowInStock(_formatStock(stock));

    // Similar names (A4 paper Economy / Premium) differ by code: show it.
    final sku = product.sku?.trim();
    final identity = sku == null || sku.isEmpty ? null : sku;

    return Opacity(
      opacity: isOut ? DsOpacity.o50 : DsOpacity.o100,
      child: Stack(
        children: [
          if (showSeparator)
            PositionedDirectional(
              top: 0,
              start: ds.space.sm + ds.space(_thumb) + ds.space.sm,
              end: 0,
              child: const DsDivider(),
            ),
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: ds.space(60)),
            child: Padding(
              padding: EdgeInsetsDirectional.symmetric(
                horizontal: ds.space.sm,
                vertical: ds.space.xs,
              ),
              child: Row(
                spacing: ds.space.sm,
                children: [
                  _Thumb(product: product, size: ds.space(_thumb)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DsText.callout(
                          _productName(context, product),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (stockLabel != null)
                          DsText.footnote(
                            stockLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            color: isLow
                                ? ds.color.systemWarningForegroundPrimary
                                : ds.color.globalForegroundTertiary,
                          ),
                        // Own line: the digits that tell similar products
                        // apart sit at the end of the code.
                        if (identity != null)
                          DsText.footnote(
                            identity,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            color: ds.color.globalForegroundTertiary,
                          ),
                      ],
                    ),
                  ),
                  _PriceAndControl(
                    price: DsAmount(
                      value: _formatPrice(product.price),
                      unit: LooseSalesSetting.isLoose(product)
                          ? '${currencyLabel(context.tr, currency)} / ${tr.lsUnitKg}'
                          : currencyLabel(context.tr, currency),
                      size: DsAmountSize.body,
                      unitColor: ds.color.globalForegroundTertiary,
                    ),
                    productId: product.id,
                    control: _RowControl(
                      product: product,
                      isRestaurant: isRestaurant,
                      isOut: isOut,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _productName(BuildContext context, ProductData product) {
    final name = product.name?.trim();
    if (name == null || name.isEmpty) return context.tr.product;
    return name;
  }

  String _formatStock(double value) {
    if (value % 1 == 0) return value.toInt().toString();
    return value.toStringAsFixed(1);
  }

  String _formatPrice(String? value) {
    if (value == null) return '0';
    final parsed = double.tryParse(value);
    if (parsed == null) return value;

    final amount = parsed % 1 != 0
        ? parsed.toStringAsFixed(2)
        : parsed.toStringAsFixed(0);

    return amount.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]},',
    );
  }
}

class _Thumb extends StatelessWidget {
  final ProductData product;
  final double size;

  const _Thumb({required this.product, required this.size});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final imageUrl = product.thumbnailUrl ?? product.image;
    final hasImage = imageUrl?.trim().isNotEmpty == true;
    final id = product.id;
    final hasId = id != null && id.isNotEmpty;
    final name = product.name?.trim() ?? '';
    final letter = Center(
      child: DsText.headline(
        name.isEmpty ? '·' : name.characters.first,
        color: ds.color.globalForegroundTertiary,
      ),
    );

    return DsClip(
      borderRadius: BorderRadius.circular(ds.radius.md),
      child: SizedBox(
        width: size,
        height: size,
        child: ColoredBox(
          color: ds.color.globalBackgroundMuted,
          // A staged (not yet uploaded) image shows first (Task 6).
          child: hasImage || hasId
              ? OfflineCachedImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.cover,
                  entityType: 'product',
                  entityId: id,
                  errorWidget: hasImage ? null : letter,
                )
              : letter,
        ),
      ),
    );
  }
}

class _RowControl extends StatelessWidget {
  final ProductData product;
  final bool isRestaurant;
  final bool isOut;

  const _RowControl({
    required this.product,
    required this.isRestaurant,
    required this.isOut,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final productId = product.id;

    final quantity = context.select<PosBloc, int>(
      (bloc) => bloc.state.quantityOf(productId),
    );

    if (isOut || productId == null) {
      return SizedBox(
        width: ds.space(32),
        child: DsText.subheadline(
          '—',
          align: TextAlign.center,
          color: ds.color.globalForegroundTertiary,
        ),
      );
    }

    void add() {
      context.read<PosBloc>().add(
        PosAddProduct(product, ignoreStockLimit: isRestaurant),
      );
    }

    // Dukan: a kg product opens the amount / weight sheet instead of +1.
    if (LooseSalesSetting.isLoose(product)) {
      final line = context.select<PosBloc, PosCartItem?>((bloc) {
        for (final i in bloc.state.items) {
          if (i.product.id == productId && i.isLoose) return i;
        }
        return null;
      });
      return _LooseControl(product: product, line: line);
    }

    if (quantity == 0) {
      return Semantics(
        button: true,
        label: product.name,
        child: DsPressable(
          onPressed: add,
          excludeFromSemantics: true,
          child: _Hit(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: ds.brand.brandBackgroundSecondary,
                shape: BoxShape.circle,
              ),
              child: SizedBox(
                width: ds.space(32),
                height: ds.space(32),
                child: Center(
                  child: DsIcon(
                    PhosphorIconsRegular.plus,
                    size: 20,
                    color: ds.brand.brandForegroundSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: ds.brand.brandBackgroundSecondary,
        shape: StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(
            icon: PhosphorIconsRegular.minus,
            onTap: () =>
                context.read<PosBloc>().add(PosDecrementItem(productId)),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(minWidth: ds.space(16)),
            child: DsText.subheadline(
              '$quantity',
              align: TextAlign.center,
              color: ds.brand.brandForegroundSecondary,
              weight: 600,
            ),
          ),
          _StepButton(
            icon: PhosphorIconsRegular.plus,
            onTap: () => context.read<PosBloc>().add(
              PosIncrementItem(productId, ignoreStockLimit: isRestaurant),
            ),
          ),
        ],
      ),
    );
  }
}

/// Scale button for a loose product: opens the sheet; once the product is in
/// the cart it shows the weight and reopens the sheet to change it.
class _LooseControl extends StatelessWidget {
  final ProductData product;
  final PosCartItem? line;

  const _LooseControl({required this.product, required this.line});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final line = this.line;

    void open() => showLooseSaleEntry(
      context,
      product: product,
      editing: line,
      fromRect: looseOriginOf(context),
      currency: currencyLabel(
        tr,
        context.read<DashboardSummaryBloc>().state.summary?.currency ?? '',
      ),
    );

    if (line == null) {
      return Semantics(
        button: true,
        label: product.name,
        child: DsPressable(
          onPressed: open,
          excludeFromSemantics: true,
          child: _Hit(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: ds.brand.brandBackgroundSecondary,
                shape: BoxShape.circle,
              ),
              child: SizedBox(
                width: ds.space(40),
                height: ds.space(40),
                child: Center(
                  child: DsIcon(
                    PhosphorIconsRegular.scales,
                    size: 22,
                    color: ds.brand.brandForegroundSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return DsPressable(
      onPressed: open,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: ds.space.touch(),
          minWidth: ds.space.touch(),
        ),
        child: Center(
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: ds.brand.brandBackgroundSecondary,
              shape: const StadiumBorder(),
            ),
            child: Padding(
              padding: EdgeInsetsDirectional.symmetric(
                horizontal: ds.space.sm,
                vertical: ds.space.xs,
              ),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: DsText.subheadline(
                  looseWeightLabel(
                    line.looseKg!,
                    unitG: tr.lsUnitG,
                    unitKg: tr.lsUnitKg,
                  ),
                  color: ds.brand.brandForegroundSecondary,
                  weight: 600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _StepButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return DsPressable(
      onPressed: onTap,
      child: SizedBox(
        width: ds.space.touch(),
        height: ds.space.touch(),
        child: Center(
          child: DsIcon(
            icon,
            size: 18,
            color: ds.brand.brandForegroundSecondary,
          ),
        ),
      ),
    );
  }
}

/// Pads a small visual to the 48dp minimum touch target.
class _Hit extends StatelessWidget {
  const _Hit({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: context.ds.space.touch(),
    height: context.ds.space.touch(),
    child: Center(child: child),
  );
}

/// Price beside the control; once the product is in the cart the stepper is
/// wide, so the price moves above it and the name keeps its width.
class _PriceAndControl extends StatelessWidget {
  const _PriceAndControl({
    required this.price,
    required this.control,
    required this.productId,
  });

  final Widget price;
  final Widget control;
  final String? productId;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final inCart = context.select<PosBloc, bool>(
      (bloc) => bloc.state.quantityOf(productId) > 0,
    );
    // Capped so a huge price wraps instead of squeezing the name away.
    final cap = MediaQuery.sizeOf(context).width * 0.4;
    if (!inCart) {
      return Row(
        spacing: ds.space.sm,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: cap),
            child: price,
          ),
          control,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: cap),
          child: price,
        ),
        control,
      ],
    );
  }
}
