import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/inventory/presentation/update_stock_screen.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_delete.dart';
import 'package:flutter/widgets.dart';

enum ProductSwipeKind { updateStock, delete }

/// Which swipe actions a product row offers (pure rule, no UI).
/// Stock is only for shops and tracked products; catalog writes (delete) are
/// owner/manager only (the BE answers `forbidden` otherwise).
List<ProductSwipeKind> productSwipeKinds(
  ProductData product, {
  required bool isRestaurant,
  required bool canEditCatalog,
}) {
  return [
    if (!isRestaurant && product.trackInventory != false)
      ProductSwipeKind.updateStock,
    if (canEditCatalog) ProductSwipeKind.delete,
  ];
}

/// The swipe actions of a product row, shared by every product list
/// (Products, Category products). [onDeleted] runs after a confirmed delete.
List<DsSwipeAction> productSwipeActions(
  BuildContext context,
  ProductData product, {
  required bool isRestaurant,
  required bool canEditCatalog,
  VoidCallback? onDeleted,
}) {
  final tr = context.tr;
  return [
    for (final kind in productSwipeKinds(
      product,
      isRestaurant: isRestaurant,
      canEditCatalog: canEditCatalog,
    ))
      switch (kind) {
        ProductSwipeKind.updateStock => DsSwipeAction(
          label: tr.pcSwipeStock,
          icon: PhosphorIconsRegular.package,
          tone: DsSwipeTone.brand,
          onPressed: () => openUpdateStock(context, product: product),
        ),
        ProductSwipeKind.delete => DsSwipeAction(
          label: tr.delete,
          icon: PhosphorIconsRegular.trash,
          tone: DsSwipeTone.negative,
          onPressed: () async {
            final deleted = await confirmDeleteProduct(context, product);
            if (deleted && context.mounted) onDeleted?.call();
          },
        ),
      },
  ];
}
