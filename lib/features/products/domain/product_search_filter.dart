import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/utilities/ascii_digits.dart';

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

  // Same rule as the SQLite query: Arabic digits also match ASCII codes.
  final ascii = asciiDigits(needle);
  bool hit(String? field) {
    final f = field?.toLowerCase();
    if (f == null) return false;
    return f.contains(needle) || (ascii != needle && f.contains(ascii));
  }

  return products
      .where((p) => hit(p.name) || hit(p.sku) || hit(p.barcode))
      .toList(growable: false);
}
