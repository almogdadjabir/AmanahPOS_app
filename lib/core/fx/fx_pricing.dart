import 'package:decimal/decimal.dart';

/// The foreign-currency pricing function. Pure: no database, no clock, no
/// floats. A port of the backend's `apps/fx_pricing/pricing.py`; every case
/// of `test/fixtures/fx_test_vectors.json` must pass (see
/// `test/core/fx/fx_pricing_test.dart`).
///
///     cost_price = round_half_up(cost_foreign * rate, local_decimals)
///     raw        = cost_foreign * (1 + margin / 100) * rate   // no rounding
///     price      = round_to_step(raw, step, mode)

/// Largest price / cost price the server accepts (Decimal(12,2)).
final Decimal kFxMaxMoney = Decimal.parse('9999999999.99');

/// A computed price is above [kFxMaxMoney]: the typed rate cannot be right.
class FxRateInvalidException implements Exception {
  const FxRateInvalidException();

  @override
  String toString() => 'FX rate gives a price above $kFxMaxMoney';
}

/// Why a product does not follow a rate (`null` = it does). Order matters.
class FxReason {
  const FxReason._();
  static const disabled = 'disabled';
  static const notLinked = 'not_linked';
  static const noCost = 'no_cost';
  static const excludedNow = 'excluded_now';
  static const categoryExcluded = 'category_excluded';
  static const categoryExcludedNow = 'category_excluded_now';
}

class FxSettings {
  const FxSettings({
    required this.enabled,
    required this.defaultMarginPct,
    required this.roundingStep,
    required this.roundingMode,
    this.localDecimals = 2,
  });

  final bool enabled;
  final Decimal defaultMarginPct;

  /// 0 = no step: round to [localDecimals].
  final Decimal roundingStep;

  /// `nearest` or `up`.
  final String roundingMode;
  final int localDecimals;
}

class FxCategory {
  const FxCategory({
    required this.id,
    this.parentId,
    this.marginPct,
    this.excluded = false,
  });

  final String id;
  final String? parentId;
  final Decimal? marginPct;
  final bool excluded;
}

class FxProduct {
  const FxProduct({
    required this.id,
    this.categoryId,
    required this.linked,
    this.costForeign,
    this.marginPct,
  });

  final String id;
  final String? categoryId;
  final bool linked;
  final Decimal? costForeign;
  final Decimal? marginPct;
}

class FxExclusions {
  const FxExclusions({
    this.productIds = const {},
    this.categoryIds = const {},
  });

  static const none = FxExclusions();

  final Set<String> productIds;
  final Set<String> categoryIds;

  bool get isEmpty => productIds.isEmpty && categoryIds.isEmpty;
}

class FxMargin {
  const FxMargin(this.pct, this.source);
  final Decimal pct;

  /// `product`, `category:<id>` or `default`.
  final String source;
}

class FxPrice {
  const FxPrice({required this.price, required this.costPrice});

  /// Selling price and cost price in the local currency.
  final Decimal price;
  final Decimal costPrice;
}

class FxPricing {
  const FxPricing._();

  /// Parses a decimal from its string form (never from a double).
  static Decimal parse(Object? v) => Decimal.parse('$v'.trim());

  static Decimal? tryParse(Object? v) {
    if (v == null) return null;
    final s = '$v'.trim();
    return s.isEmpty ? null : Decimal.tryParse(s);
  }

  /// The category and its ancestors, nearest first. Stops on a cycle or a
  /// missing parent.
  static List<FxCategory> chain(
    String? categoryId,
    Map<String, FxCategory> categories,
  ) {
    final out = <FxCategory>[];
    final seen = <String>{};
    var id = categoryId;
    while (id != null && categories.containsKey(id) && seen.add(id)) {
      final node = categories[id]!;
      out.add(node);
      id = node.parentId;
    }
    return out;
  }

  static FxMargin margin(
    FxProduct p,
    Map<String, FxCategory> categories,
    FxSettings s,
  ) {
    if (p.marginPct != null) return FxMargin(p.marginPct!, 'product');
    for (final c in chain(p.categoryId, categories)) {
      if (c.marginPct != null) {
        return FxMargin(c.marginPct!, 'category:${c.id}');
      }
    }
    return FxMargin(s.defaultMarginPct, 'default');
  }

  /// `null` when the product follows the rate, else why not.
  static String? ineligibleReason(
    FxProduct p,
    Map<String, FxCategory> categories,
    FxSettings s, [
    FxExclusions ex = FxExclusions.none,
  ]) {
    if (!s.enabled) return FxReason.disabled;
    if (!p.linked) return FxReason.notLinked;
    if (p.costForeign == null) return FxReason.noCost;
    if (ex.productIds.contains(p.id)) return FxReason.excludedNow;
    for (final c in chain(p.categoryId, categories)) {
      if (c.excluded) return FxReason.categoryExcluded;
      if (ex.categoryIds.contains(c.id)) return FxReason.categoryExcludedNow;
    }
    return null;
  }

  /// Exact: both values are scaled to one integer scale, so the division
  /// rounds on whole numbers. Values are never negative.
  static Decimal _toStep(Decimal raw, Decimal step, String mode) {
    final scale = raw.scale > step.scale ? raw.scale : step.scale;
    final a = raw.shift(scale).toBigInt();
    final b = step.shift(scale).toBigInt();
    final units = mode == 'up'
        ? (a + b - BigInt.one) ~/ b
        : (a * BigInt.two + b) ~/ (b * BigInt.two);
    return Decimal.fromBigInt(units) * step;
  }

  static Decimal _roundToStep(Decimal raw, Decimal step, String mode, int dp) {
    if (step <= Decimal.zero) return raw.round(scale: dp);
    var value = _toStep(raw, step, mode);
    if (value == Decimal.zero && raw > Decimal.zero) value = step;
    return value.round(scale: dp);
  }

  /// (price, cost price) for one product. Throws [FxRateInvalidException]
  /// when either is above [kFxMaxMoney].
  static FxPrice price({
    required Decimal costForeign,
    required Decimal marginPct,
    required Decimal rate,
    required FxSettings settings,
  }) {
    final dp = settings.localDecimals;
    final cost = (costForeign * rate).round(scale: dp);
    final raw =
        (costForeign * (Decimal.fromInt(100) + marginPct) * rate).shift(-2);
    final price = _roundToStep(
      raw,
      settings.roundingStep,
      settings.roundingMode,
      dp,
    );
    if (price > kFxMaxMoney || cost > kFxMaxMoney) {
      throw const FxRateInvalidException();
    }
    return FxPrice(price: price, costPrice: cost);
  }

  /// Fixed-decimal money text (`6831000.00`), as stored on product rows.
  static String money(Decimal v, int dp) => v.toStringAsFixed(dp);

  /// {productId: price} for every eligible product. Throws
  /// [FxRateInvalidException] if any result is out of range (nothing is
  /// returned, so a bad rate is never half applied).
  static Map<String, FxPrice> reprice(
    Iterable<FxProduct> products,
    Map<String, FxCategory> categories,
    FxSettings settings,
    Decimal rate, [
    FxExclusions exclusions = FxExclusions.none,
  ]) {
    final out = <String, FxPrice>{};
    for (final p in products) {
      if (ineligibleReason(p, categories, settings, exclusions) != null) {
        continue;
      }
      out[p.id] = price(
        costForeign: p.costForeign!,
        marginPct: margin(p, categories, settings).pct,
        rate: rate,
        settings: settings,
      );
    }
    return out;
  }
}
