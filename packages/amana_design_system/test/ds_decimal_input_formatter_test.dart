import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

TextEditingValue _fmt(DsDecimalInputFormatter f, String text) =>
    f.formatEditUpdate(
      TextEditingValue.empty,
      TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      ),
    );

void main() {
  group('normalize', () {
    test('Arabic-Indic and Persian digits become ASCII', () {
      expect(DsDecimalInputFormatter.normalize('١٢٣٤'), '1234');
      expect(DsDecimalInputFormatter.normalize('۱۲۳'), '123');
    });
    test('Arabic decimal separator becomes a dot, grouping is dropped', () {
      expect(DsDecimalInputFormatter.normalize('١٢٫٥٠'), '12.50');
      expect(DsDecimalInputFormatter.normalize('١٬٠٠٠'), '1000');
    });
    test('a single comma with 1-2 digits after is a decimal separator', () {
      expect(DsDecimalInputFormatter.normalize('12,5'), '12.5');
    });
    test('thousands grouping is never read as a decimal', () {
      expect(DsDecimalInputFormatter.normalize('1,234'), '1234');
      expect(DsDecimalInputFormatter.normalize('1,234,567'), '1234567');
    });
  });

  group('typing', () {
    final money = DsDecimalInputFormatter(maxDecimals: 2);
    test('letters, signs and exponents are dropped', () {
      expect(_fmt(money, '1e5').text, '15');
      expect(_fmt(money, '-5').text, '5');
      expect(_fmt(money, '+5').text, '5');
      expect(_fmt(money, 'NaN').text, '');
    });
    test('second dot and extra decimals are refused', () {
      expect(_fmt(money, '1.2.3').text, '1.23');
      expect(_fmt(money, '1.234').text, '1.23');
    });
    test('Arabic digits typed are converted', () {
      expect(_fmt(money, '١٢٫٥').text, '12.5');
    });
    test('integer mode has no dot', () {
      expect(_fmt(DsDecimalInputFormatter.integer(), '1.5').text, '15');
    });
  });
}
