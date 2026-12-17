import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/core/offline/presentation/widgets/offline_cached_image.dart';
import 'package:amana_pos/core/sync/catalog_sync_marks.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/presentation/utils/product_image_url.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_format.dart';
import 'package:amana_pos/features/sync/presentation/widgets/catalog_sync_pill.dart';
import 'package:amana_pos/utilities/content_direction.dart';
import 'package:flutter/material.dart';

void openProductDetail(BuildContext context, ProductData product) {
  Navigator.of(context).pushNamed(
    RouteStrings.productDetailScreen,
    arguments: {'product': product},
  );
}

/// Square thumbnail with the first letter as the fallback. [size] and
/// [radius] are design-frame values (scaled by the design system).
class ProductThumb extends StatelessWidget {
  final ProductData product;
  final double size;
  final double radius;

  const ProductThumb({
    super.key,
    required this.product,
    this.size = 44,
    this.radius = 11,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final url = product.listImageUrl;
    final id = product.id;
    final name = product.name?.trim() ?? '';
    final letter = Center(
      child: DsText.headline(
        name.isEmpty ? '·' : name.characters.first,
        color: ds.color.globalForegroundSecondary,
      ),
    );

    return DsClip(
      borderRadius: BorderRadius.circular(ds.space(radius)),
      child: SizedBox(
        width: ds.space(size),
        height: ds.space(size),
        child: ColoredBox(
          color: ds.color.globalBackgroundMuted,
          // A staged (not yet uploaded) image shows first.
          child: url != null || (id != null && id.isNotEmpty)
              ? OfflineCachedImage(
                  imageUrl: url,
                  fit: BoxFit.cover,
                  entityType: 'product',
                  entityId: id,
                  errorWidget: url == null ? letter : null,
                )
              : letter,
        ),
      ),
    );
  }
}

/// A product name in its own reading direction (an Arabic name in an English
/// app reads right to left, and the other way round).
class _ProductName extends StatelessWidget {
  final String name;
  final Color color;
  final bool isHeadline;
  final int maxLines;

  const _ProductName({
    required this.name,
    required this.color,
    this.isHeadline = true,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: name.contentDirection,
      child: isHeadline
          ? DsText.headline(
              name,
              color: color,
              maxLines: maxLines,
              overflow: TextOverflow.ellipsis,
            )
          : DsText.subheadline(
              name,
              color: color,
              maxLines: maxLines,
              overflow: TextOverflow.ellipsis,
            ),
    );
  }
}

/// One grouped-list row: thumbnail, name, subtitle, price, chevron.
class ProductRow extends StatelessWidget {
  final ProductData product;
  final bool isRestaurant;
  final bool showCategory;
  final VoidCallback? onTap;

  /// "Not synced" / "Sync failed" pill after the name.
  final CatalogSyncMark syncMark;

  const ProductRow({
    super.key,
    required this.product,
    required this.isRestaurant,
    this.showCategory = true,
    this.onTap,
    this.syncMark = CatalogSyncMark.synced,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;

    final isActive = product.isActive != false;
    final level = productStockLevel(product, isRestaurant: isRestaurant);
    final stockText = isActive
        ? productStockText(context, product, level)
        : null;
    final category = product.categoryName?.trim();
    final name = productDisplayName(context, product);

    final parts = <String>[
      if (showCategory && category != null && category.isNotEmpty) category,
      ?stockText,
    ];
    final subtitle = parts.join(' · ');
    final identity = productIdentity(product);
    final stockHighlight =
        isActive &&
        (level == ProductStockLevel.low || level == ProductStockLevel.out);

    return DsListItem(
      onTap: onTap ?? () => openProductDetail(context, product),
      leading: ProductThumb(product: product),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DsAmount(
            value: formatPrice(product.price),
            size: DsAmountSize.headline,
            singleLine: true,
          ),
          DsGap.h(ds.space.xs),
          const DsListTrailing(variant: DsListTrailingVariant.chevron),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: _ProductName(
                  name: name,
                  color: isActive
                      ? ds.color.globalForegroundPrimary
                      : ds.color.globalForegroundSecondary,
                ),
              ),
              if (!isActive) ...[
                DsGap.h(ds.space.xs),
                DsPill(
                  tr.inactive,
                  tone: DsPillTone.muted,
                  size: DsPillSize.sm,
                ),
              ],
            ],
          ),
          if (subtitle.isNotEmpty)
            DsText.footnote(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              color: stockHighlight
                  ? productStockColor(context, level)
                  : ds.color.globalForegroundTertiary,
            ),
          // Its own line: beside the name the pill squeezed long names to "A…".
          if (syncMark != CatalogSyncMark.synced)
            Padding(
              padding: EdgeInsets.only(top: ds.space.xs2),
              child: CatalogSyncPill(mark: syncMark),
            ),
          // Similar names differ by code: its own line, the end of a code
          // is what tells products apart.
          if (identity != null)
            DsText.footnote(
              identity,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              color: ds.color.globalForegroundTertiary,
            ),
        ],
      ),
    );
  }
}

/// Inset grouped card of [ProductRow]s with dividers. Optional swipe actions
/// per row.
class ProductListGroup extends StatelessWidget {
  final List<ProductData> products;
  final bool isRestaurant;
  final bool showCategory;
  final List<DsSwipeAction> Function(ProductData product)? swipeActions;
  final CatalogSyncMarks syncMarks;

  const ProductListGroup({
    super.key,
    required this.products,
    required this.isRestaurant,
    this.showCategory = true,
    this.swipeActions,
    this.syncMarks = CatalogSyncMarks.none,
  });

  @override
  Widget build(BuildContext context) {
    return DsList(
      hasBackground: true,
      hasDivider: true,
      spacing: DsSpace.zero,
      children: [
        for (var i = 0; i < products.length; i++)
          _wrap(
            products[i],
            ProductRow(
              key: ValueKey(products[i].id ?? i),
              product: products[i],
              isRestaurant: isRestaurant,
              showCategory: showCategory,
              syncMark: syncMarks.markOf(products[i].id),
            ),
          ),
      ],
    );
  }

  Widget _wrap(ProductData product, Widget row) {
    final actions = swipeActions?.call(product);
    if (actions == null || actions.isEmpty) return row;
    return DsSwipeActions(actions: actions, child: row);
  }
}

/// Lazy [ProductListGroup]: only the rows near the viewport are built, so a
/// catalog of thousands of products scrolls and rebuilds in constant time.
/// One rounded card with dividers.
class SliverProductListGroup extends StatelessWidget {
  final List<ProductData> products;
  final bool isRestaurant;
  final bool showCategory;
  final List<DsSwipeAction> Function(ProductData product)? swipeActions;
  final CatalogSyncMarks syncMarks;

  const SliverProductListGroup({
    super.key,
    required this.products,
    required this.isRestaurant,
    this.showCategory = true,
    this.swipeActions,
    this.syncMarks = CatalogSyncMarks.none,
  });

  @override
  Widget build(BuildContext context) {
    return DsSliverList.builder(
      itemCount: products.length,
      hasBackground: true,
      hasDivider: true,
      spacing: DsSpace.zero,
      itemBuilder: (context, i) {
        final product = products[i];
        final row = ProductRow(
          key: ValueKey(product.id ?? i),
          product: product,
          isRestaurant: isRestaurant,
          showCategory: showCategory,
          syncMark: syncMarks.markOf(product.id),
        );
        final actions = swipeActions?.call(product);
        if (actions == null || actions.isEmpty) return row;
        return DsSwipeActions(actions: actions, child: row);
      },
    );
  }
}

/// Lazy 2-column grid of [ProductGridTile]s (sliver, not shrink-wrapped).
class SliverProductGrid extends StatelessWidget {
  final List<ProductData> products;
  final bool isRestaurant;
  final CatalogSyncMarks syncMarks;

  /// Compact (no big image area) tiles. Null = decided from [products]; a
  /// screen that filters passes the decision of the WHOLE catalog so the
  /// layout does not jump while searching.
  final bool? compact;

  const SliverProductGrid({
    super.key,
    required this.products,
    required this.isRestaurant,
    required this.syncMarks,
    this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final gap = ds.space.sm;
    final width = MediaQuery.sizeOf(context).width - ds.space.md * 2;
    final tile = (width - gap) / 2;
    // A catalog with almost no pictures: no big grey image box per tile.
    final compact = this.compact ?? catalogIsMostlyImageless(products);
    final textScale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    final extent = compact
        ? ds.space(168) * textScale
        : (tile - ds.space.lg) / 1.25 + ds.space(134);

    return SliverGrid.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: gap,
        mainAxisSpacing: gap,
        mainAxisExtent: extent,
      ),
      itemCount: products.length,
      itemBuilder: (_, i) => ProductGridTile(
        key: ValueKey(products[i].id ?? i),
        product: products[i],
        isRestaurant: isRestaurant,
        syncMark: syncMarks.markOf(products[i].id),
        compact: compact,
      ),
    );
  }
}

/// Grid tile for the grid layout.
const double _tileThumbRadius = 12;

class ProductGridTile extends StatelessWidget {
  final ProductData product;
  final bool isRestaurant;

  /// "Not synced" / "Sync failed" pill over the image.
  final CatalogSyncMark syncMark;

  /// No large image area (the catalog has almost no pictures): a small
  /// thumbnail, then the name over two lines.
  final bool compact;

  const ProductGridTile({
    super.key,
    required this.product,
    required this.isRestaurant,
    this.syncMark = CatalogSyncMark.synced,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;

    final isActive = product.isActive != false;
    final level = productStockLevel(product, isRestaurant: isRestaurant);
    final stockText = isActive
        ? productStockText(context, product, level)
        : tr.inactive;
    final highlight =
        isActive &&
        (level == ProductStockLevel.low || level == ProductStockLevel.out);
    final name = productDisplayName(context, product);
    final identity = productIdentity(product);

    return DsPressable(
      onPressed: () => openProductDetail(context, product),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: ds.color.globalBackgroundElevated,
          shadows: DsEffects.shadowDefault(ds.color.shadowDefault),
          shape: DsShape.adaptive(
            borderRadius: BorderRadius.circular(ds.radius.lg),
          ),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            ds.space.xs,
            ds.space.xs,
            ds.space.xs,
            ds.space.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (compact)
                Row(
                  children: [
                    Opacity(
                      opacity: isActive ? 1 : DsOpacity.o50,
                      child: ProductThumb(
                        product: product,
                        size: 36,
                        radius: _tileThumbRadius,
                      ),
                    ),
                    if (syncMark != CatalogSyncMark.synced)
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          // Shrinks rather than overflows the narrow tile.
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: CatalogSyncPill(mark: syncMark),
                          ),
                        ),
                      ),
                  ],
                )
              else
                AspectRatio(
                  aspectRatio: 1.25,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Opacity(
                          opacity: isActive ? 1 : DsOpacity.o50,
                          child: LayoutBuilder(
                            builder: (context, c) => ProductThumb(
                              product: product,
                              size: c.maxWidth / ds.metrics.scale,
                              radius: _tileThumbRadius,
                            ),
                          ),
                        ),
                      ),
                      if (syncMark != CatalogSyncMark.synced)
                        PositionedDirectional(
                          top: ds.space.xs2,
                          start: ds.space.xs2,
                          child: CatalogSyncPill(mark: syncMark),
                        ),
                    ],
                  ),
                ),
              DsGap.v(ds.space.xs),
              _ProductName(
                name: name,
                color: ds.color.globalForegroundPrimary,
                isHeadline: false,
                maxLines: compact ? 2 : 1,
              ),
              if (identity != null)
                DsText.footnote(
                  identity,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  color: ds.color.globalForegroundTertiary,
                ),
              if (stockText != null)
                DsText.footnote(
                  stockText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  color: highlight
                      ? productStockColor(context, level)
                      : ds.color.globalForegroundTertiary,
                ),
              DsGap.v(ds.space.xs2),
              DsAmount(
                value: formatPrice(product.price),
                size: DsAmountSize.headline,
                singleLine: true,
                align: DsAmountAlign.start,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
