import 'package:amana_pos/features/pos/domain/loose_sale_math.dart';
import 'package:amana_pos/features/pos/domain/sale_math.dart';
import 'package:flutter_test/flutter_test.dart';

String _total(LooseSale s) =>
    (ExactDecimal.parse(s.kg) * ExactDecimal.parse(s.unitPrice)).toFixed(2);

void main() {
  group('sack pricing (50 kg, 150000, 20%)', () {
    test('cost per kg', () {
      expect(
        LooseSaleMath.costPerKg(packKg: '50', packCost: '150000'),
        '3000.00',
      );
    });
    test('price from profit', () {
      expect(
        LooseSaleMath.priceFromProfit(costPerKg: '3000.00', profitPct: '20'),
        '3600.00',
      );
    });
    test('profit from price', () {
      expect(
        LooseSaleMath.profitPctFromPrice(
          costPerKg: '3000.00',
          pricePerKg: '3600.00',
        ),
        '20.00',
      );
    });
  });

  group('fromMoney', () {
    test('2000 -> 555 g, charged exactly 2000', () {
      final s = LooseSaleMath.fromMoney(pricePerKg: '3600.00', money: '2000')!;
      expect(s.kg, '0.555');
      expect(s.money, '2000.00');
      expect(_total(s), '2000.00');
    });
    test('money below one 5 g step returns null', () {
      expect(
        LooseSaleMath.fromMoney(pricePerKg: '3600.00', money: '10'),
        isNull,
      );
    });
    test('zero price or zero money returns null', () {
      expect(LooseSaleMath.fromMoney(pricePerKg: '0', money: '2000'), isNull);
      expect(
        LooseSaleMath.fromMoney(pricePerKg: '3600.00', money: '0'),
        isNull,
      );
    });
  });

  group('fromGrams', () {
    test('15 g -> 54 rounds to 50', () {
      final s = LooseSaleMath.fromGrams(pricePerKg: '3600.00', grams: 15)!;
      expect(s.kg, '0.015');
      expect(s.money, '50.00');
      expect(_total(s), '50.00');
    });
    test('1000 g -> 3600 at the shelf price', () {
      final s = LooseSaleMath.fromGrams(pricePerKg: '3600.00', grams: 1000)!;
      expect(s.money, '3600.00');
      expect(s.unitPrice, '3600.00');
    });
    test('tiny weight whose money rounds to zero keeps exact money', () {
      final s = LooseSaleMath.fromGrams(pricePerKg: '3600.00', grams: 2)!;
      expect(s.money, '7.20');
    });
    test('zero price or grams returns null', () {
      expect(LooseSaleMath.fromGrams(pricePerKg: '0', grams: 100), isNull);
      expect(LooseSaleMath.fromGrams(pricePerKg: '3600.00', grams: 0), isNull);
    });
  });

  test('gramsOf', () {
    expect(LooseSaleMath.gramsOf('0.555'), 555);
    expect(LooseSaleMath.gramsOf('2'), 2000);
  });
}
