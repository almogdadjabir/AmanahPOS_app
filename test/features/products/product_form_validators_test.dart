import 'package:amana_pos/features/products/presentation/widgets/product_form_validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseMoney', () {
    test('accepts plain, decimal and Arabic-Indic amounts', () {
      expect(ProductFormValidators.parseMoney('12.34'), '12.34');
      expect(ProductFormValidators.parseMoney('0'), '0');
      expect(ProductFormValidators.parseMoney(' ١٢٫٣٤ '), '12.34');
      expect(ProductFormValidators.parseMoney('1,000'), '1000');
    });
    test('refuses what money cannot be', () {
      for (final bad in [
        '',
        '-5',
        '1e5',
        'NaN',
        'Infinity',
        '1.234',
        '1.2.3',
        '12345678901',
        '+4',
        'abc',
      ]) {
        expect(ProductFormValidators.parseMoney(bad), isNull, reason: bad);
      }
    });
  });

  test('parseQuantity allows 3 decimals', () {
    expect(ProductFormValidators.parseQuantity('2.125'), '2.125');
    expect(ProductFormValidators.parseQuantity('2.1256'), isNull);
    expect(ProductFormValidators.parseQuantity('-1'), isNull);
  });

  test('parseWhole refuses fractions and signs', () {
    expect(ProductFormValidators.parseWhole('٣٠'), '30');
    expect(ProductFormValidators.parseWhole('3.5'), isNull);
    expect(ProductFormValidators.parseWhole('-3'), isNull);
  });
}
