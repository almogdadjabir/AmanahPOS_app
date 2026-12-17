import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/core/sync/catalog_sync_marks.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_row.dart';
import 'package:flutter/widgets.dart';

/// The product collection every product screen renders: a lazy grouped list
/// (with optional swipe actions) or a lazy 2-column grid. One place decides
/// list vs grid so Products and Category products cannot drift apart.
/// Swipe actions apply to the list layout only (grid tiles have no swipe).
class SliverProductCollection extends StatelessWidget {
  final List<ProductData> products;
  final bool isGrid;
  final bool isRestaurant;
  final bool showCategory;
  final CatalogSyncMarks syncMarks;
  final List<DsSwipeAction> Function(ProductData product)? swipeActions;

  /// See [SliverProductGrid.compact].
  final bool? compactGrid;

  const SliverProductCollection({
    super.key,
    required this.products,
    required this.isGrid,
    required this.isRestaurant,
    this.showCategory = true,
    this.syncMarks = CatalogSyncMarks.none,
    this.swipeActions,
    this.compactGrid,
  });

  @override
  Widget build(BuildContext context) {
    if (isGrid) {
      return SliverProductGrid(
        products: products,
        isRestaurant: isRestaurant,
        syncMarks: syncMarks,
        compact: compactGrid,
      );
    }
    return SliverProductListGroup(
      products: products,
      isRestaurant: isRestaurant,
      showCategory: showCategory,
      syncMarks: syncMarks,
      swipeActions: swipeActions,
    );
  }
}
