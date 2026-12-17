import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/presentation/utils/catalog_view.dart';
import 'package:flutter_test/flutter_test.dart';

ProductData _p(
  String id, {
  String price = '10',
  double? stock,
  bool track = true,
  double? min,
  String? created,
}) => ProductData(
  id: id,
  name: id,
  price: price,
  stockLevel: stock,
  trackInventory: track,
  minStockLevel: min,
  createdAt: created,
  isActive: true,
);

void main() {
  final all = [
    _p('a', price: '30', stock: 50, created: '2026-01-01T00:00:00Z'),
    _p('b', price: '5', stock: 0, created: '2026-03-01T00:00:00Z'),
    _p('c', price: '20', stock: 2, min: 5, created: '2026-02-01T00:00:00Z'),
    _p('d', price: '20', track: false, created: '2026-04-01T00:00:00Z'),
  ];
  List<String> ids(List<ProductData> l) => [for (final p in l) p.id!];

  test('defaults return the list untouched', () {
    expect(applyCatalogView(all, isRestaurant: false), same(all));
  });

  test('stock filters cover the whole list', () {
    List<String> f(ProductStockFilter s) =>
        ids(applyCatalogView(all, stock: s, isRestaurant: false));
    expect(f(ProductStockFilter.out), ['b']);
    expect(f(ProductStockFilter.low), ['c']);
    expect(f(ProductStockFilter.untracked), ['d']);
  });

  test('restaurants track no stock', () {
    expect(
      ids(
        applyCatalogView(
          all,
          stock: ProductStockFilter.untracked,
          isRestaurant: true,
        ),
      ),
      ['a', 'b', 'c', 'd'],
    );
  });

  test('sorts are real orders, ties keep the name order', () {
    List<String> s(ProductSort o) =>
        ids(applyCatalogView(all, sort: o, isRestaurant: false));
    expect(s(ProductSort.priceLow), ['b', 'c', 'd', 'a']);
    expect(s(ProductSort.priceHigh), ['a', 'c', 'd', 'b']);
    expect(s(ProductSort.newest), ['d', 'b', 'c', 'a']);
    expect(s(ProductSort.stockLow), [
      'b',
      'c',
      'a',
      'd',
    ], reason: 'lowest stock first, untracked last');
  });

  test('filter and sort combine', () {
    expect(
      ids(
        applyCatalogView(
          all,
          stock: ProductStockFilter.out,
          sort: ProductSort.priceHigh,
          isRestaurant: false,
        ),
      ),
      ['b'],
    );
  });
}
