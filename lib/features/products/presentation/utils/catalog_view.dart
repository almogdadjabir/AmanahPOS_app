import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_format.dart';

/// Which products by their stock state.
enum ProductStockFilter { all, low, out, untracked }

enum ProductSort { name, newest, priceLow, priceHigh, stockLow }

/// [products] (the WHOLE local list, not a page) narrowed by [stock] and
/// ordered by [sort]. [ProductSort.name] keeps the incoming order (SQLite
/// already sorts by name, case-insensitive). Ties keep that order, so the
/// result is stable.
List<ProductData> applyCatalogView(
  List<ProductData> products, {
  ProductStockFilter stock = ProductStockFilter.all,
  ProductSort sort = ProductSort.name,
  required bool isRestaurant,
}) {
  if (stock == ProductStockFilter.all && sort == ProductSort.name) {
    return products;
  }

  ProductStockLevel level(ProductData p) =>
      productStockLevel(p, isRestaurant: isRestaurant);

  final kept = <(int, ProductData)>[
    for (final (i, p) in products.indexed)
      if (switch (stock) {
        ProductStockFilter.all => true,
        ProductStockFilter.low => level(p) == ProductStockLevel.low,
        ProductStockFilter.out => level(p) == ProductStockLevel.out,
        ProductStockFilter.untracked => level(p) == ProductStockLevel.untracked,
      })
        (i, p),
  ];

  double price(ProductData p) => double.tryParse(p.price ?? '') ?? 0;
  // Untracked products have no quantity to rank: they go last.
  double stockKey(ProductData p) => level(p) == ProductStockLevel.untracked
      ? double.infinity
      : (p.stockLevel ?? 0);

  int cmp((int, ProductData) a, (int, ProductData) b) {
    final c = switch (sort) {
      ProductSort.name => 0,
      // ISO timestamps order as text; newest first; unknown dates last.
      ProductSort.newest => (b.$2.createdAt ?? '').compareTo(
        a.$2.createdAt ?? '',
      ),
      ProductSort.priceLow => price(a.$2).compareTo(price(b.$2)),
      ProductSort.priceHigh => price(b.$2).compareTo(price(a.$2)),
      ProductSort.stockLow => stockKey(a.$2).compareTo(stockKey(b.$2)),
    };
    return c != 0 ? c : a.$1.compareTo(b.$1);
  }

  if (sort != ProductSort.name) kept.sort(cmp);
  return [for (final e in kept) e.$2];
}
