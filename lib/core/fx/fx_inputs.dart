import 'package:decimal/decimal.dart';

import '../sync/catalog_support.dart';

/// What the product form sends about dollar pricing.
class FxProductInput {
  const FxProductInput({
    required this.linked,
    this.costForeign,
    this.marginPct,
  });

  /// "Price follows the dollar".
  final bool linked;

  /// Cost in the pricing currency; blank/null clears it.
  final String? costForeign;

  /// Profit %; blank/null = inherit (category, then shop default).
  final String? marginPct;
}

/// What the category form sends about dollar pricing.
class FxCategoryInput {
  const FxCategoryInput({this.marginPct, this.excluded = false});

  /// Profit %; blank/null = inherit.
  final String? marginPct;

  /// "Don't follow the rate".
  final bool excluded;
}

/// Input checks to the bounds of the pricing vectors: cost up to 4 decimals,
/// rate up to 6, profit 0..1000 with up to 3 decimals.
class FxInputs {
  const FxInputs._();

  static final RegExp _cost = RegExp(r'^\d{1,10}(\.\d{1,4})?$');
  static final RegExp _rate = RegExp(r'^\d{1,14}(\.\d{1,6})?$');
  static final RegExp _margin = RegExp(r'^\d{1,4}(\.\d{1,3})?$');
  static final RegExp _step = RegExp(r'^\d{1,10}(\.\d{1,4})?$');

  static String? _blank(String? s) {
    final t = s?.trim() ?? '';
    return t.isEmpty ? null : t;
  }

  /// Normalised cost text or null when blank. Throws on a bad value.
  static String? cost(String? raw) {
    final s = _blank(raw);
    if (s == null) return null;
    if (!_cost.hasMatch(s)) {
      throw const CatalogValidationException(
        'Cost must be a number with at most 4 decimals',
      );
    }
    return s;
  }

  static String? margin(String? raw) {
    final s = _blank(raw);
    if (s == null) return null;
    if (!_margin.hasMatch(s) || Decimal.parse(s) > Decimal.fromInt(1000)) {
      throw const CatalogValidationException(
        'Profit must be between 0 and 1000',
      );
    }
    return s;
  }

  /// A rate typed by the owner: > 0, up to 6 decimals.
  static Decimal rate(String? raw) {
    final s = _blank(raw)?.replaceAll(',', '');
    if (s == null || !_rate.hasMatch(s)) {
      throw const CatalogValidationException(
        'Rate must be a number with at most 6 decimals',
      );
    }
    final d = Decimal.parse(s);
    if (d <= Decimal.zero) {
      throw const CatalogValidationException('Rate must be above 0');
    }
    return d;
  }

  static String step(String? raw) {
    final s = _blank(raw) ?? '0';
    if (!_step.hasMatch(s)) {
      throw const CatalogValidationException(
        'Rounding must be a number with at most 4 decimals',
      );
    }
    return s;
  }

  /// Whole-number-style text of a [Decimal] without a trailing `.0`.
  static String plain(Decimal d) => d.toString();
}
