import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_delete.dart';
import 'package:amana_pos/l10n/app_localizations_ar.dart';
import 'package:amana_pos/l10n/app_localizations_en.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final en = AppLocalizationsEn();

  test('tracked product with stock says what happens to the stock', () {
    const p = ProductData(trackInventory: true, stockLevel: 12);
    final s = productDeleteConsequence(en, p);
    expect(s, contains('12 in stock'));
    expect(s, contains('Past sales'));
  });

  test('no stock line when untracked or empty', () {
    expect(
      productDeleteConsequence(
        en,
        const ProductData(trackInventory: false, stockLevel: 5),
      ),
      isNot(contains('in stock')),
    );
    expect(
      productDeleteConsequence(
        en,
        const ProductData(trackInventory: true, stockLevel: 0),
      ),
      isNot(contains('in stock')),
    );
  });

  test('fractional stock keeps its decimals; Arabic copy renders', () {
    expect(
      productDeleteConsequence(
        en,
        const ProductData(trackInventory: true, stockLevel: 2.5),
      ),
      contains('2.5 in stock'),
    );
    expect(
      productDeleteConsequence(
        AppLocalizationsAr(),
        const ProductData(trackInventory: true, stockLevel: 3),
      ),
      contains('3'),
    );
  });
}
