import 'package:amana_pos/features/products/domain/product_profit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('100 cost, 150 price: profit 50, margin 33.33 %, markup 50 %', () {
    final r = ProductProfit.of(cost: '100', price: '150')!;
    expect(r.profit, 50);
    expect(r.marginPct, closeTo(33.3333, 1e-3));
    expect(r.markupPct, 50);
    expect(r.belowCost, isFalse);
  });

  test('175 price keeps the cost basis', () {
    final r = ProductProfit.of(cost: '100.00', price: '175')!;
    expect(r.profit, 75);
    expect(r.markupPct, 75);
  });

  test('selling below cost is a negative profit', () {
    final r = ProductProfit.of(cost: '100', price: '80')!;
    expect(r.profit, -20);
    expect(r.belowCost, isTrue);
    expect(r.marginPct, closeTo(-25, 1e-9));
    expect(r.markupPct, -20);
  });

  test('selling at cost', () {
    final r = ProductProfit.of(cost: '10', price: '10')!;
    expect(r.atCost, isTrue);
    expect(r.marginPct, 0);
  });

  test('no cost basis, no profit claim', () {
    expect(ProductProfit.of(cost: null, price: '10'), isNull);
    expect(ProductProfit.of(cost: '', price: '10'), isNull);
    expect(ProductProfit.of(cost: '0', price: '10'), isNull);
    expect(ProductProfit.of(cost: '0.00', price: '10'), isNull);
    expect(ProductProfit.of(cost: 'abc', price: '10'), isNull);
    expect(ProductProfit.of(cost: '5', price: null), isNull);
  });

  test('a free product with a cost has no margin share', () {
    final r = ProductProfit.of(cost: '5', price: '0')!;
    expect(r.profit, -5);
    expect(r.marginPct, isNull);
    expect(r.markupPct, -100);
  });

  test('fractional prices are exact (no float drift)', () {
    final r = ProductProfit.of(cost: '0.10', price: '0.30')!;
    expect(r.profit, 0.2);
    expect(r.markupPct, 200);
  });

  test('very large amounts', () {
    final r = ProductProfit.of(cost: '9000000000', price: '9000000100')!;
    expect(r.profit, 100);
  });
}
