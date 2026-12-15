import 'package:amana_pos/features/pos/domain/loose_sale_math.dart';

/// "555 g" below one kilo, "1.25 kg" from one kilo up (up to 3 decimals,
/// trailing zeros dropped). Units are passed in already localized.
String looseWeightLabel(
  String kg, {
  required String unitG,
  required String unitKg,
}) {
  final grams = LooseSaleMath.gramsOf(kg);
  if (grams < 1000) return '$grams $unitG';
  final whole = grams ~/ 1000;
  final rest = grams % 1000;
  if (rest == 0) return '$whole $unitKg';
  var frac = rest.toString().padLeft(3, '0');
  frac = frac.replaceFirst(RegExp(r'0+$'), '');
  return '$whole.$frac $unitKg';
}
