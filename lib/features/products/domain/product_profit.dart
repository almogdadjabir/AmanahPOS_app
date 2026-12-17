/// Expected gross profit of ONE selling unit from its purchase cost and
/// selling price. Three different numbers, never to be mixed up:
///  - [profit]: price - cost (money),
///  - [marginPct]: profit / PRICE (what share of the price is profit),
///  - [markupPct]: profit / COST (how much was added on top of the cost).
/// 100 cost, 150 price: profit 50, margin 33.33 %, markup 50 %.
///
/// Not realized accounting profit (no discounts, tax, waste, FX moves).
class ProductProfit {
  const ProductProfit._({
    required this.profit,
    required this.marginPct,
    required this.markupPct,
  });

  /// price - cost, in the currency's units (negative = selling below cost).
  final double profit;

  /// null when the price is 0 (no share to speak of).
  final double? marginPct;

  /// null when the cost is 0 (nothing to add on top of).
  final double? markupPct;

  bool get belowCost => profit < 0;
  bool get atCost => profit == 0;

  static final RegExp _money = RegExp(r'^\d{1,10}(\.\d{1,2})?$');

  /// Null when the cost basis is unknown (blank, unparsable) or the cost is
  /// 0 / unset (the default for a product created without one): nothing
  /// honest can be said about its profit.
  static ProductProfit? of({String? cost, String? price}) {
    final c = _cents(cost);
    final p = _cents(price);
    if (c == null || p == null || c <= 0) return null;
    final profit = p - c;
    return ProductProfit._(
      profit: profit / 100,
      marginPct: p == 0 ? null : profit * 100 / p,
      markupPct: profit * 100 / c,
    );
  }

  static int? _cents(String? raw) {
    final t = raw?.trim() ?? '';
    if (!_money.hasMatch(t)) return null;
    final parts = t.split('.');
    final frac = parts.length == 2 ? parts[1].padRight(2, '0') : '00';
    return int.parse(parts[0]) * 100 + int.parse(frac);
  }
}
