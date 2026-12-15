import 'package:amana_pos/features/pos/presentation/widgets/loose_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String f(String kg) => looseWeightLabel(kg, unitG: 'g', unitKg: 'kg');
  test('below a kilo shows grams', () {
    expect(f('0.555'), '555 g');
    expect(f('0.015'), '15 g');
  });
  test('a kilo and over shows kg without trailing zeros', () {
    expect(f('1.000'), '1 kg');
    expect(f('1.250'), '1.25 kg');
    expect(f('2.005'), '2.005 kg');
  });
}
