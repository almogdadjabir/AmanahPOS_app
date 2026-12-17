import 'package:amana_pos/features/inventory/data/local/stock_list_store.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_format.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'stock_test_db.dart';

void main() {
  test(
    'negative is its own state: counted apart from zero, most negative first',
    () async {
      final (odb, db) = await openStockDb(40);
      addTearDown(db.close);
      // p20, p40 are out (0). Make two negative and one more zero.
      await db.update('stock', {'quantity': -85}, where: "product_id = 'p20'");
      await db.update('stock', {'quantity': -5}, where: "product_id = 'p40'");
      final store = StockListStore(db: odb);

      final c = await store.counts('shop1');
      expect(c.negative, 2);
      // Both are still "out" for the attention total, but zero excludes them.
      expect(c.out, 2);
      expect(c.zero, 0);
      expect(c.attention, c.low + c.out);

      final page = await store.attentionPage(
        'shop1',
        null,
        50,
        negativeOnly: true,
      );
      expect([for (final r in page.rows) r.id], ['p20', 'p40']);
      expect(page.rows.first.isNegative, isTrue);
      expect(page.rows.first.qty, -85);

      // The attention list leads with them too (emptiest first).
      final attn = await store.attentionPage('shop1', null, 5);
      expect(attn.rows.first.id, 'p20');
    },
  );

  test('a stock of exactly zero is out, not negative', () async {
    final (odb, db) = await openStockDb(20);
    addTearDown(db.close);
    final store = StockListStore(db: odb);
    final c = await store.counts('shop1');
    expect(c.out, 1); // p20
    expect(c.negative, 0);
    expect(c.zero, 1);
    final page = await store.attentionPage(
      'shop1',
      null,
      50,
      negativeOnly: true,
    );
    expect(page.rows, isEmpty);
  });

  test('negative follows a sale that goes below zero (live counter)', () async {
    final (odb, db) = await openStockDb(10);
    addTearDown(db.close);
    final store = StockListStore(db: odb);
    expect((await store.counts('shop1')).negative, 0);
    await db.update('stock', {'quantity': -1}, where: "product_id = 'p1'");
    expect((await store.counts('shop1')).negative, 1);
    await db.update('stock', {'quantity': 4}, where: "product_id = 'p1'");
    expect((await store.counts('shop1')).negative, 0);
  });

  testWidgets('quantities carry their unit, localized', (t) async {
    late BuildContext ctx;
    for (final (locale, expected) in [
      (const Locale('en'), ['0.08 kg', '0.5 L', '3 pack', '12', '12 m', '7']),
      (
        const Locale('ar'),
        ['0.08 كجم', '0.5 لتر', '3 عبوة', '12', '12 متر', '7'],
      ),
    ]) {
      await t.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (c) {
              ctx = c;
              return const SizedBox();
            },
          ),
        ),
      );
      expect(
        [
          formatQtyUnit(ctx, 0.08, 'kg'),
          formatQtyUnit(ctx, 0.5, 'l'),
          formatQtyUnit(ctx, 3, 'pack'),
          formatQtyUnit(ctx, 12, 'pcs'),
          formatQtyUnit(ctx, 12, 'm'),
          formatQtyUnit(ctx, 7, null),
        ],
        expected,
        reason: '$locale',
      );
    }
    // Negative keeps its sign, an unknown unit shows as typed.
    expect(formatQtyUnit(ctx, -85, 'kg'), '-85 كجم');
    expect(formatQtyUnit(ctx, 2, 'bag'), '2 bag');
  });
}
