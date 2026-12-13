import 'package:amana_pos/core/fx/fx_currency_words.dart';
import 'package:amana_pos/core/fx/fx_local.dart';
import 'package:amana_pos/core/fx/fx_pricing.dart';
import 'package:amana_pos/core/fx/fx_service.dart';
import 'package:amana_pos/core/sync/local_writer.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart' show getIt;
import 'package:decimal/decimal.dart';

/// What the product and category forms need to know about dollar pricing,
/// read once when the form opens. Null from [fxFormDataLoader] = the business
/// has it off (the forms show nothing of it).
class FxFormData {
  const FxFormData({
    required this.currency,
    required this.nameEn,
    required this.nameAr,
    required this.rate,
    required this.settings,
    required this.categories,
    required this.categoryNames,
  });

  final String currency;
  final String? nameEn;
  final String? nameAr;

  /// The business's current rate, null until the first one is confirmed.
  final Decimal? rate;
  final FxSettings settings;
  final Map<String, FxCategory> categories;
  final Map<String, String> categoryNames;

  FxCurrencyWords words({required bool arabic}) => FxCurrencyWords.of(
    code: currency,
    nameEn: nameEn,
    nameAr: nameAr,
    arabic: arabic,
  );

  /// Where a product's profit comes from when it has none of its own.
  FxMargin inherited(String? categoryId) => FxPricing.margin(
    FxProduct(id: '', categoryId: categoryId, linked: true),
    categories,
    settings,
  );

  /// The name of the category an inherited margin comes from, else null.
  String? sourceName(FxMargin m) {
    if (!m.source.startsWith('category:')) return null;
    return categoryNames[m.source.substring('category:'.length)];
  }

  /// Price and cost price for the typed values at the current rate, or null
  /// when there is no rate, the cost is blank/invalid, or the rate is out of
  /// range.
  FxPrice? compute({
    required String costText,
    required String marginText,
    required String? categoryId,
  }) {
    final r = rate;
    final cost = FxPricing.tryParse(costText.trim());
    if (r == null || cost == null) return null;
    final typed = FxPricing.tryParse(marginText.trim());
    final m =
        typed ??
        FxPricing.margin(
          FxProduct(id: '', categoryId: categoryId, linked: true),
          categories,
          settings,
        ).pct;
    try {
      return FxPricing.price(
        costForeign: cost,
        marginPct: m,
        rate: r,
        settings: settings,
      );
    } on FxRateInvalidException {
      return null;
    }
  }
}

Future<FxFormData?> _defaultLoad() async {
  final service = getIt<FxService>();
  final biz = await service.business();
  if (biz == null || !biz.enabled || biz.currency == null) return null;
  final currencies = await service.currencies();
  String? en;
  String? ar;
  for (final c in currencies) {
    if (c.code == biz.currency) {
      en = c.nameEn;
      ar = c.nameAr;
    }
  }
  const fx = FxLocal();
  final writer = getIt<LocalWriter>();
  final cats = await writer.read(fx.loadCategories);
  final names = await writer.read((db) async {
    final rows = await db.query('categories', columns: ['id', 'name']);
    return {
      for (final r in rows) r['id'] as String: (r['name'] as String?) ?? '',
    };
  });
  return FxFormData(
    currency: biz.currency!,
    nameEn: en,
    nameAr: ar,
    rate: biz.rate,
    settings: biz.settings,
    categories: cats,
    categoryNames: names,
  );
}

/// Replaceable in tests.
Future<FxFormData?> Function() fxFormDataLoader = _defaultLoad;

/// `10.000` -> `10`, `12.50` -> `12.5`.
String fxPlain(Decimal d) {
  final s = d.toString();
  if (!s.contains('.')) return s;
  return s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}

/// `6831000.00` -> `6,831,000`; keeps decimals only when they are not zero.
String fxGrouped(Decimal d) {
  final plain = fxPlain(d);
  final parts = plain.split('.');
  final whole = parts[0].replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]},',
  );
  return parts.length > 1 ? '$whole.${parts[1]}' : whole;
}
