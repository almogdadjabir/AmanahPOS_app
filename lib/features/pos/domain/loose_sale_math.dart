import 'sale_math.dart';

/// A loose (by weight / by amount) sale resolved to exact values.
///
/// [unitPrice] is the effective price per kg that makes `kg x unitPrice`
/// round (2 dp) to [money], the amount the customer actually pays. The shelf
/// price is not changed.
class LooseSale {
  const LooseSale({
    required this.kg,
    required this.money,
    required this.unitPrice,
  });

  /// Kilograms, 3 decimals (1 g precision).
  final String kg;

  /// What the customer pays, 2 decimals.
  final String money;

  /// Effective price per kg, 2 decimals.
  final String unitPrice;

  @override
  bool operator ==(Object other) =>
      other is LooseSale &&
      other.kg == kg &&
      other.money == money &&
      other.unitPrice == unitPrice;

  @override
  int get hashCode => Object.hash(kg, money, unitPrice);
}

/// Pure, exact (no doubles) math for selling kg products by amount or weight.
abstract final class LooseSaleMath {
  /// By money: the weight is rounded DOWN to this many grams.
  static const int gramStep = 5;

  /// By weight: the money is rounded to the nearest multiple of this.
  static const int moneyStep = 50;

  static final BigInt _ten = BigInt.from(10);
  static BigInt _pow(int n) => _ten.pow(n);

  static ExactDecimal? _tryParse(String raw) {
    try {
      return ExactDecimal.parse(raw);
    } on FormatException {
      return null;
    }
  }

  /// Cents (2 dp units) of a decimal string; zero when unparsable.
  static BigInt _cents(String raw) =>
      _tryParse(raw)?.roundTo(2) ?? BigInt.zero;

  /// Sack cost / sack kg, 2 dp. `'0.00'` when the size is not positive.
  static String costPerKg({required String packKg, required String packCost}) {
    final kg = _tryParse(packKg);
    final cost = _tryParse(packCost);
    if (kg == null || cost == null || kg.units <= BigInt.zero) return '0.00';
    // cents = cost*100 / kg, both scaled.
    final num = cost.units * BigInt.from(100) * _pow(kg.scale);
    final den = _pow(cost.scale) * kg.units;
    return ExactDecimal.formatUnits(ExactDecimal.divRoundHalfUp(num, den), 2);
  }

  /// cost x (1 + profit%), 2 dp.
  static String priceFromProfit({
    required String costPerKg,
    required String profitPct,
  }) {
    final pct = _tryParse(profitPct);
    if (pct == null) return '0.00';
    final cost = _cents(costPerKg);
    final hundred = BigInt.from(100) * _pow(pct.scale);
    final cents = ExactDecimal.divRoundHalfUp(
      cost * (hundred + pct.units),
      hundred,
    );
    return ExactDecimal.formatUnits(cents, 2);
  }

  /// (price - cost) / cost in percent, 2 dp. `'0.00'` when cost is not positive.
  static String profitPctFromPrice({
    required String costPerKg,
    required String pricePerKg,
  }) {
    final cost = _cents(costPerKg);
    final price = _cents(pricePerKg);
    if (cost <= BigInt.zero) return '0.00';
    final units = ExactDecimal.divRoundHalfUp(
      (price - cost) * BigInt.from(10000),
      cost,
    );
    return ExactDecimal.formatUnits(units, 2);
  }

  /// Customer pays [money]; how much to weigh. Null when the price or money
  /// is not positive or the weight rounds down to zero.
  static LooseSale? fromMoney({
    required String pricePerKg,
    required String money,
  }) {
    final price = _cents(pricePerKg);
    final paid = _cents(money);
    if (price <= BigInt.zero || paid <= BigInt.zero) return null;
    // grams = paid / price * 1000 (cents cancel), floored to the step.
    final step = BigInt.from(gramStep);
    final grams = (paid * BigInt.from(1000) ~/ price ~/ step) * step;
    if (grams <= BigInt.zero) return null;
    return _build(grams: grams, moneyCents: paid);
  }

  /// Customer asks for [grams]; how much to charge (rounded to [moneyStep]).
  static LooseSale? fromGrams({
    required String pricePerKg,
    required int grams,
  }) {
    final price = _cents(pricePerKg);
    if (price <= BigInt.zero || grams <= 0) return null;
    final g = BigInt.from(grams);
    final exact = ExactDecimal.divRoundHalfUp(
      g * price,
      BigInt.from(1000),
    );
    if (exact <= BigInt.zero) return null;
    final step = BigInt.from(moneyStep * 100);
    final stepped = ExactDecimal.divRoundHalfUp(exact, step) * step;
    return _build(grams: g, moneyCents: stepped > BigInt.zero ? stepped : exact);
  }

  /// Whole grams of a kg decimal string.
  static int gramsOf(String kg) {
    final d = _tryParse(kg);
    if (d == null) return 0;
    return (d * ExactDecimal(BigInt.from(1000), 0)).roundTo(0).toInt();
  }

  static LooseSale _build({required BigInt grams, required BigInt moneyCents}) {
    // unit price (cents per kg) = money / kg = money * 1000 / grams.
    final unit = ExactDecimal.divRoundHalfUp(
      moneyCents * BigInt.from(1000),
      grams,
    );
    return LooseSale(
      kg: ExactDecimal.formatUnits(grams, 3),
      money: ExactDecimal.formatUnits(moneyCents, 2),
      unitPrice: ExactDecimal.formatUnits(unit, 2),
    );
  }
}
