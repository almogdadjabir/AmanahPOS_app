import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/domain/product_search_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const cola = ProductData(id: '1', name: 'Cola Zero', sku: 'DRK-01');
  const juice = ProductData(id: '2', name: 'Orange Juice', barcode: '6001234');
  const bread = ProductData(id: '3', name: 'Bread');
  const nameless = ProductData(id: '4');
  const all = [cola, juice, bread, nameless];

  test('blank query returns the list unchanged', () {
    expect(filterProductsBySearch(all, ''), same(all));
    expect(filterProductsBySearch(all, '   '), same(all));
  });

  test('matches the name case-insensitively', () {
    expect(filterProductsBySearch(all, 'COLA'), [cola]);
  });

  test('matches a fragment of the name', () {
    expect(filterProductsBySearch(all, 'ang'), [juice]);
  });

  test('matches sku and barcode', () {
    expect(filterProductsBySearch(all, 'drk'), [cola]);
    expect(filterProductsBySearch(all, '6001'), [juice]);
  });

  test('trims the query and skips products without text fields', () {
    expect(filterProductsBySearch(all, '  bread '), [bread]);
    expect(filterProductsBySearch(all, 'zzz'), isEmpty);
  });

  test('Arabic-Indic digits find an ASCII barcode', () {
    final hits = filterProductsBySearch(all, '٦٠٠١');
    expect(hits.map((p) => p.id), ['2']);
  });
}
