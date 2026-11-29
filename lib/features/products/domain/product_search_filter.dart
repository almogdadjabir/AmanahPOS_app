import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';

/// In-memory product search with the same semantics as the SQLite query
/// (`OfflineLocalCache.getProducts(search:)`): a case-insensitive "contains"
/// over name, SKU and barcode. A blank [query] returns [products] as is.
///
/// Shared by every product list that already holds its products in memory
/// (e.g. the category product list), so the matching rule lives in one place.
List<ProductData> filterProductsBySearch(
  List<ProductData> products,
  String query,
) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return products;

  bool hit(String? field) => field?.toLowerCase().contains(needle) ?? false;

  return products
      .where((p) => hit(p.name) || hit(p.sku) || hit(p.barcode))
      .toList(growable: false);
}
