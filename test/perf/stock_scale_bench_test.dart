import 'dart:io';

import 'package:amana_pos/core/offline/offline_db.dart';
import 'package:amana_pos/core/offline/stock_index_schema.dart';
import 'package:amana_pos/features/inventory/data/local/expiry_report_store.dart';
import 'package:amana_pos/features/inventory/data/local/stock_list_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Stock screens at 2,000 vs 2,000,000 products. The 2M case runs when
/// `STOCK_BENCH_2M=1` (about a minute to seed). Mix: 5% low, 1% out, 2% of
/// the products carry a batch inside its alert window.
const _shop = 'shop1';
const _runs = 15;
final _today = DateTime(2026, 6, 15);

Future<Database> _open(String path) => openDatabase(
  path,
  version: OfflineDb.schemaVersion,
  onConfigure: OfflineDb.onConfigure,
  onCreate: OfflineDb.onCreate,
);

Future<void> _seed(Database db, int n) async {
  await StockIndexSchema.dropTriggers(db);
  for (final i in const [
    'idx_stock_attn',
    'idx_stock_name',
    'idx_stock_psku',
    'idx_stock_pbarcode',
    'idx_products_nc_name',
    'idx_products_nc_sku',
    'idx_products_nc_barcode',
    'idx_expiry_alert',
    'idx_expiry_date',
  ]) {
    await db.execute('DROP INDEX IF EXISTS $i');
  }
  const chunk = 250000;
  for (var from = 1; from <= n; from += chunk) {
    final to = from + chunk - 1 > n ? n : from + chunk - 1;
    final seq =
        'WITH RECURSIVE s(n) AS (SELECT $from UNION ALL SELECT n+1 FROM s '
        'WHERE n < $to) ';
    await db.execute(
      '${seq}INSERT INTO products(id, name, sku, barcode, price, '
      'stock_level, json, track_inventory, is_active, min_level) '
      "SELECT 'p'||n, 'Item '||printf('%07d', n), 'SKU'||n, "
      "printf('%013d', n), '1.00', 0, "
      '\'{"id":"p\'||n||\'","name":"Item \'||n||\'","track_inventory":true,'
      '"min_stock_level":10}\', 1, 1, 10 FROM s',
    );
    await db.execute(
      '${seq}INSERT INTO stock(id, product_id, shop_id, quantity, '
      "base_quantity, json, pname, psku, pbarcode, listed, needs) "
      "SELECT 's'||n, 'p'||n, '$_shop', "
      'CASE WHEN n % 100 = 0 THEN 0 WHEN n % 100 BETWEEN 1 AND 5 THEN 5 '
      "ELSE 50 + n % 50 END, '0', '{}', 'Item '||printf('%07d', n), "
      "'SKU'||n, printf('%013d', n), 1, "
      'CASE WHEN n % 100 = 0 THEN 2 WHEN n % 100 BETWEEN 1 AND 5 THEN 1 '
      'ELSE 0 END FROM s',
    );
    await db.execute(
      '${seq}INSERT INTO expiry_batches(id, shop_id, product_id, '
      'expiry_date, alert_date, quantity) '
      "SELECT 'e'||n, '$_shop', 'p'||n, '2026-06-20', '2026-06-01', 3 "
      'FROM s WHERE n % 50 = 7',
    );
  }
  await db.execute('UPDATE expiry_batches SET on_hand = quantity');
  await StockIndexSchema.createIndexes(db);
  await StockIndexSchema.rebuildCounts(db);
  await StockIndexSchema.createTriggers(db);
}

class _Result {
  final timings = <String, double>{};
}

Future<double> _median(Future<void> Function() body) async {
  await body();
  final t = <int>[];
  for (var i = 0; i < _runs; i++) {
    final sw = Stopwatch()..start();
    await body();
    sw.stop();
    t.add(sw.elapsedMicroseconds);
  }
  t.sort();
  return t[t.length ~/ 2] / 1000;
}

Future<_Result> _measure(Database db, int n) async {
  final store = StockListStore(
    db: OfflineDb.forTesting(db),
    clock: () => _today,
  );
  final r = _Result();
  final t = r.timings;
  final a = await store.attentionPage(_shop, null, 40);
  final al = await store.allPage(_shop, null, 40);
  final ex = await store.expiringPage(_shop, null, 40);
  expect(a.rows.length, 40);
  expect(al.rows.length, 40);
  expect(ex.rows.length, 40);
  t['first page (attention)'] = await _median(
    () => store.attentionPage(_shop, null, 40),
  );
  t['first page (all)'] = await _median(() => store.allPage(_shop, null, 40));
  t['first page (expiring)'] = await _median(
    () => store.expiringPage(_shop, null, 40),
  );
  // A deep page: anchor taken from 60% of the way down (keyset, no OFFSET).
  final deep = await db.rawQuery(
    'SELECT pname, product_id FROM stock WHERE shop_id = ? AND listed = 1 '
    'AND pname >= ? ORDER BY pname, product_id LIMIT 1',
    [_shop, 'Item ${(n * 0.6).round().toString().padLeft(7, '0')}'],
  );
  final anchor = [deep.first['pname'], deep.first['product_id']];
  t['next page (all, 60% deep)'] = await _median(
    () => store.allPage(_shop, anchor, 40),
  );
  t['next page (attention)'] = await _median(
    () => store.attentionPage(_shop, a.next, 40),
  );
  t['search prefix (name)'] = await _median(
    () => store.search(_shop, 'Item 00012', 40),
  );
  t['search prefix (sku)'] = await _median(
    () => store.search(_shop, 'SKU1234', 40),
  );
  t['search barcode (exact)'] = await _median(
    () => store.search(_shop, '0000000001234', 40),
  );
  t['scan barcode (byCode)'] = await _median(
    () => store.byCode(_shop, '0000000001234'),
  );
  t['count: low+out+all+expiring'] = await _median(() => store.counts(_shop));
  t['count screen first page'] = await _median(
    () => store.productsPage(_shop, null, 40),
  );
  t['finder search'] = await _median(
    () => store.searchProducts(_shop, 'Item 00012', 30),
  );
  final c = await store.counts(_shop);
  expect(c.all, n);
  expect(c.out, n ~/ 100);
  expect(c.low, n ~/ 100 * 5);
  expect(c.expiring, (n + 42) ~/ 50);
  return r;
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory dir;
  setUpAll(() async => dir = await Directory.systemTemp.createTemp('stockb'));
  tearDownAll(() async {
    if (dir.existsSync()) await dir.delete(recursive: true);
  });

  test(
    '2k vs 2M: pages, search and counts stay flat',
    () async {
      final big = Platform.environment['STOCK_BENCH_2M'] == '1';
      final small = await _open('${dir.path}/small.db');
      await _seed(small, 2000);
      final s = await _measure(small, 2000);
      await small.close();

      final lines = StringBuffer(
        '\n${'case'.padRight(34)}      2k ms     2M ms\n',
      );
      _Result? m;
      if (big) {
        final bigDb = await _open('${dir.path}/big.db');
        final sw = Stopwatch()..start();
        await _seed(bigDb, 2000000);
        // ignore: avoid_print
        print('seeded 2M in ${sw.elapsed}');
        m = await _measure(bigDb, 2000000);
        await bigDb.close();
      }
      for (final k in s.timings.keys) {
        lines.writeln(
          '${k.padRight(34)}${s.timings[k]!.toStringAsFixed(3).padLeft(10)}'
          '${m == null ? '' : m.timings[k]!.toStringAsFixed(3).padLeft(10)}',
        );
      }
      // ignore: avoid_print
      print(lines);
      if (m == null) return;
      for (final k in s.timings.keys) {
        final isCount = k.startsWith('count:');
        final budget = isCount ? 100.0 : 50.0;
        final small = s.timings[k]!;
        final large = m.timings[k]!;
        expect(large, lessThan(budget), reason: '$k 2M too slow');
        // Sub-millisecond timings are noise: compare against a 2ms floor.
        expect(
          large,
          lessThanOrEqualTo(3 * (small < 2 ? 2 : small)),
          reason: '$k 2M vs 2k',
        );
      }
    },
    timeout: const Timeout(Duration(minutes: 15)),
  );

  test(
    'expiry report: chart, categories and pages at 2k vs 2M batches',
    () async {
      final big = Platform.environment['STOCK_BENCH_2M'] == '1';
      final small = await _open('${dir.path}/exp_small.db');
      await _seedBatches(small, 2000);
      final s = await _measureReport(small, 2000);
      await small.close();
      _Result? m;
      if (big) {
        final bigDb = await _open('${dir.path}/exp_big.db');
        final sw = Stopwatch()..start();
        await _seedBatches(bigDb, 2000000);
        // ignore: avoid_print
        print('seeded 2M batches in ${sw.elapsed}');
        m = await _measureReport(bigDb, 2000000);
        await bigDb.close();
      }
      final lines = StringBuffer(
        '\n${'expiry case'.padRight(34)}      2k ms     2M ms\n',
      );
      for (final k in s.timings.keys) {
        lines.writeln(
          '${k.padRight(34)}${s.timings[k]!.toStringAsFixed(3).padLeft(10)}'
          '${m == null ? '' : m.timings[k]!.toStringAsFixed(3).padLeft(10)}',
        );
      }
      // ignore: avoid_print
      print(lines);
      if (m == null) return;
      for (final k in s.timings.keys) {
        final large = m.timings[k]!;
        final small = s.timings[k]!;
        if (k.startsWith('aggregate:')) {
          // An aggregate reads the batches of its date window, so it grows
          // with them; it must still answer well inside a second or two.
          expect(large, lessThan(2500), reason: '$k 2M too slow');
        } else {
          expect(large, lessThan(50), reason: '$k 2M too slow');
          expect(
            large,
            lessThanOrEqualTo(3 * (small < 2 ? 2 : small)),
            reason: '$k 2M vs 2k',
          );
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 20)),
  );
}

/// [n] batches over [n] ~/ 4 products (20 categories). Expiry dates spread
/// from 60 days ago to 670 days ahead of the bench "today".
Future<void> _seedBatches(Database db, int n) async {
  await StockIndexSchema.dropTriggers(db);
  for (final i in const [
    'idx_stock_attn',
    'idx_stock_name',
    'idx_stock_psku',
    'idx_stock_pbarcode',
    'idx_products_nc_name',
    'idx_products_nc_sku',
    'idx_products_nc_barcode',
    'idx_expiry_alert',
    'idx_expiry_date',
  ]) {
    await db.execute('DROP INDEX IF EXISTS $i');
  }
  final products = n ~/ 4 < 500 ? 500 : n ~/ 4;
  for (var c = 0; c < 20; c++) {
    await db.insert('categories', {
      'id': 'c$c',
      'name': 'Category $c',
      'json': '{}',
    });
  }
  const chunk = 250000;
  for (var from = 1; from <= products; from += chunk) {
    final to = from + chunk - 1 > products ? products : from + chunk - 1;
    await db.execute(
      'WITH RECURSIVE s(n) AS (SELECT $from UNION ALL SELECT n+1 FROM s '
      'WHERE n < $to) '
      'INSERT INTO products(id, category_id, name, sku, barcode, price, '
      'stock_level, json, track_inventory, is_active, min_level, cost_price) '
      "SELECT 'p'||n, 'c'||(n % 20), 'Item '||printf('%07d', n), 'SKU'||n, "
      "printf('%013d', n), '1.00', 0, "
      '\'{"id":"p\'||n||\'","name":"Item \'||n||\'","track_inventory":true}\', '
      '1, 1, 10, 1 + n % 97 FROM s',
    );
  }
  for (var from = 1; from <= n; from += chunk) {
    final to = from + chunk - 1 > n ? n : from + chunk - 1;
    await db.execute(
      'WITH RECURSIVE s(n) AS (SELECT $from UNION ALL SELECT n+1 FROM s '
      'WHERE n < $to) '
      'INSERT INTO expiry_batches(id, shop_id, product_id, expiry_date, '
      'alert_date, quantity, unit_cost, category_id, active) '
      "SELECT 'e'||n, '$_shop', 'p'||(1 + n % $products), "
      "date('2026-06-15', ((n * 7) % 730 - 60) || ' days'), "
      "date('2026-06-15', ((n * 7) % 730 - 60) || ' days'), 1 + n % 9, "
      "1 + (1 + n % $products) % 97, 'c'||((1 + n % $products) % 20), 1 FROM s",
    );
  }
  // Seeded without triggers: every batch is still on the shelf.
  await db.execute('UPDATE expiry_batches SET on_hand = quantity');
  await StockIndexSchema.createIndexes(db);
}

Future<_Result> _measureReport(Database db, int n) async {
  final store = ExpiryReportStore(
    db: OfflineDb.forTesting(db),
    clock: () => _today,
  );
  final r = _Result();
  final t = r.timings;
  // Exactness against an independent plain count.
  final chart = await store.chart(_shop, ExpiryRange.month);
  final truth = await db.rawQuery(
    'SELECT COUNT(*) AS n, SUM(quantity) AS u FROM expiry_batches '
    "WHERE shop_id = ? AND quantity > 0 AND expiry_date < '2026-07-15'",
    [_shop],
  );
  expect(chart.batches, truth.first['n']);
  expect(chart.units, (truth.first['u'] as num).toDouble());
  expect(chart.buckets.length, ExpiryRange.month.bucketCount);
  final cats = await store.categories(_shop, ExpiryRange.month, byCost: true);
  expect(cats.length, 5);
  final counts = await store.counts(_shop);
  expect(counts.all, greaterThan(0));

  t['aggregate: chart 14d'] = await _median(
    () => store.chart(_shop, ExpiryRange.twoWeeks),
  );
  t['aggregate: chart 30d'] = await _median(
    () => store.chart(_shop, ExpiryRange.month),
  );
  t['aggregate: chart 90d (weekly)'] = await _median(
    () => store.chart(_shop, ExpiryRange.quarter),
  );
  t['aggregate: categories 30d'] = await _median(
    () => store.categories(_shop, ExpiryRange.month, byCost: true),
  );
  t['aggregate: headline'] = await _median(() => store.headline(_shop));
  t['aggregate: chip counts'] = await _median(() => store.counts(_shop));
  t['forecast (top 20)'] = await _median(
    () => store.forecast(_shop, ExpiryRange.month),
  );
  t['scrub: one bar'] = await _median(
    () => store.bucketBatches(_shop, ExpiryRange.month, 9),
  );
  final first = await store.batchesPage(_shop, BatchFilter.all, null, 40);
  expect(first.rows.length, 40);
  t['batches first page (all)'] = await _median(
    () => store.batchesPage(_shop, BatchFilter.all, null, 40),
  );
  final deep = await db.rawQuery(
    'SELECT expiry_date, id FROM expiry_batches WHERE shop_id = ? '
    "AND quantity > 0 AND expiry_date >= '2026-06-15' "
    'ORDER BY expiry_date, id '
    'LIMIT 1 OFFSET ?',
    [_shop, counts.all ~/ 2],
  );
  final anchor = [deep.first['expiry_date'], deep.first['id']];
  t['batches next page (50% deep)'] = await _median(
    () => store.batchesPage(_shop, BatchFilter.all, anchor, 40),
  );
  t['batches search (name prefix)'] = await _median(
    () => store.searchPage(_shop, BatchFilter.all, 'Item 00012', null, 40),
  );
  return r;
}
