import 'dart:convert';
import 'dart:io';

import 'package:amana_pos/core/fx/fx_pricing.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final doc =
      jsonDecode(File('test/fixtures/fx_test_vectors.json').readAsStringSync())
          as Map<String, dynamic>;
  Decimal? d(Object? v) => FxPricing.tryParse(v);

  final categories = {
    for (final e in (doc['categories'] as Map<String, dynamic>).entries)
      e.key: FxCategory(
        id: e.key,
        parentId: (e.value as Map)['parent'] as String?,
        marginPct: d((e.value as Map)['margin']),
        excluded: (e.value as Map)['excluded'] == true,
      ),
  };
  final cases = (doc['cases'] as List).cast<Map<String, dynamic>>();

  test('vector file has the 40 golden cases', () {
    expect(cases.length, 40);
  });

  for (final c in cases) {
    test(c['name'] as String, () {
      final s = c['settings'] as Map<String, dynamic>;
      final settings = FxSettings(
        enabled: s['enabled'] == true,
        defaultMarginPct: d(s['default_margin_pct'])!,
        roundingStep: d(s['rounding_step'])!,
        roundingMode: s['rounding_mode'] as String,
        localDecimals: s['local_decimals'] as int,
      );
      final p = c['product'] as Map<String, dynamic>;
      final product = FxProduct(
        id: p['id'] as String,
        categoryId: p['category_id'] as String?,
        linked: p['linked'] == true,
        costForeign: d(p['cost_foreign']),
        marginPct: d(p['margin_pct']),
      );
      final ex = FxExclusions(
        productIds: {...(c['excluded_product_ids'] as List).cast<String>()},
        categoryIds: {...(c['excluded_category_ids'] as List).cast<String>()},
      );
      final expected = c['expected'] as Map<String, dynamic>;
      final reason = FxPricing.ineligibleReason(
        product,
        categories,
        settings,
        ex,
      );
      expect(reason == null, expected['eligible'], reason: 'eligible');
      if (reason != null) {
        expect(reason, expected['reason']);
        return;
      }
      final m = FxPricing.margin(product, categories, settings);
      expect(m.pct, d(expected['margin_pct']), reason: 'margin');
      expect(m.source, expected['margin_source'], reason: 'margin source');
      final out = FxPricing.price(
        costForeign: product.costForeign!,
        marginPct: m.pct,
        rate: d(c['rate'])!,
        settings: settings,
      );
      expect(out.price, d(expected['price']), reason: 'price');
      expect(out.costPrice, d(expected['cost_price']), reason: 'cost_price');
    });
  }

  test('a rate that gives a price above 9,999,999,999.99 is refused', () {
    final settings = FxSettings(
      enabled: true,
      defaultMarginPct: Decimal.parse('10'),
      roundingStep: Decimal.parse('100'),
      roundingMode: 'up',
    );
    expect(
      () => FxPricing.price(
        costForeign: Decimal.parse('900'),
        marginPct: Decimal.parse('10'),
        rate: Decimal.parse('99999999999'),
        settings: settings,
      ),
      throwsA(isA<FxRateInvalidException>()),
    );
  });
}
