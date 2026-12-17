import 'package:amana_pos/features/pos/domain/product_search.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:flutter_test/flutter_test.dart';

ProductData p(
  String id,
  String name, {
  String? sku,
  String? barcode,
  String? cat,
  bool active = true,
}) => ProductData.fromJson({
  'id': id,
  'name': name,
  'sku': sku,
  'barcode': barcode,
  'category': cat,
  'price': '10',
  'is_active': active,
});

void main() {
  final list = [
    p('1', 'A4 paper Economy', sku: 'A4-E', barcode: '6001'),
    p('2', 'A4 paper Premium', sku: 'A4-P', barcode: '6002'),
    p('3', 'ورق أبيض', sku: 'W1', cat: 'c1'),
    p('4', 'Hidden', active: false),
  ];

  test('empty query keeps order and drops inactive', () {
    expect(searchProducts(list, query: '  ').map((e) => e.id), ['1', '2', '3']);
  });

  test('exact barcode or SKU ranks first', () {
    expect(searchProducts(list, query: 'a4-p').first.id, '2');
    expect(searchProducts(list, query: '6001').first.id, '1');
  });

  test('Arabic-Indic digits and extra spaces still match', () {
    expect(searchProducts(list, query: ' ٦٠٠١ ').map((e) => e.id), ['1']);
    expect(searchProducts(list, query: 'a4   paper').length, 2);
  });

  test('alef forms fold together', () {
    expect(searchProducts(list, query: 'ابيض').map((e) => e.id), ['3']);
  });

  test('category and search combine; no result is empty', () {
    expect(searchProducts(list, query: 'ورق', categoryId: 'c1').length, 1);
    expect(searchProducts(list, query: 'a4', categoryId: 'c1'), isEmpty);
    expect(searchProducts(list, query: 'zzz'), isEmpty);
  });
}
