import 'dart:async';

import 'package:amana_pos/core/offline/offline_db.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/features/inventory/data/local/expiry_report_store.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/expiry_batches_cubit.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/expiry_report_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' show ConflictAlgorithm;

import 'stock_test_db.dart';

Future<void> _settle([int ms = 40]) =>
    Future<void>.delayed(Duration(milliseconds: ms));

final _today = DateTime(2026, 6, 15);

String _day(int plus) {
  final d = DateTime(_today.year, _today.month, _today.day + plus);
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

void main() {
  late ExpiryReportStore store;
  late dynamic db;

  Future<void> batch(
    String id,
    String product,
    int plus,
    double qty, {
    String shop = 'shop1',
  }) => db.insert('expiry_batches', {
    'id': id,
    'shop_id': shop,
    'product_id': product,
    'expiry_date': _day(plus),
    'alert_date': _day(plus - 7),
    'quantity': qty,
  });

  late OfflineDb odb;

  setUp(() async {
    final (o, d) = await openStockDb(30);
    odb = o;
    db = d;
    store = ExpiryReportStore(db: odb, clock: () => _today);
    await batch('b-old', 'p1', -40, 5); // long expired: "Earlier" bar
    await batch('b-yest', 'p1', -1, 2);
    await batch('b-today', 'p2', 0, 3);
    await batch('b-3', 'p2', 3, 4);
    await batch('b-3b', 'p3', 3, 1);
    await batch('b-20', 'p1', 20, 6);
    await batch('b-200', 'p1', 200, 9); // outside every range
    await batch('b-other-shop', 'p1', 3, 50, shop: 'shop2');
    await batch('b-empty', 'p1', 4, 0); // no stock left
    // Set after the batches: the triggers copy cost and category onto them.
    // p1..p3: cost 10 / 20 / 0; p1,p2 in category c1, p3 without one.
    await db.insert('categories', {'id': 'c1', 'name': 'Dairy', 'json': '{}'});
    await db.update(
      'products',
      {'cost_price': 10, 'category_id': 'c1'},
      where: 'id = ?',
      whereArgs: ['p1'],
    );
    await db.update(
      'products',
      {'cost_price': 20, 'category_id': 'c1'},
      where: 'id = ?',
      whereArgs: ['p2'],
    );
  });
  tearDown(() => db.close());

  group('store', () {
    test(
      'chart groups by day, exact, earlier folded into the first bar',
      () async {
        final c = await store.chart('shop1', ExpiryRange.month);
        expect(c.buckets.length, ExpiryRange.month.bucketCount);
        // todayBucket = 6: yesterday is bar 5, "earlier" is bar 0.
        expect(c.buckets[0].batches, 1);
        expect(c.buckets[0].units, 5);
        expect(c.buckets[5].units, 2);
        expect(c.buckets[5].cost, 20); // 2 x 10
        expect(c.buckets[6].units, 3); // today
        expect(c.buckets[6].cost, 60);
        expect(c.buckets[9].batches, 2); // +3 days
        expect(c.buckets[9].cost, 4 * 20 + 1 * 0);
        expect(c.buckets[26].units, 6); // +20 days
        // The +200 day batch and other shops/empty batches are not counted.
        expect(c.batches, 6);
      },
    );

    test('90 day view buckets by week', () async {
      final c = await store.chart('shop1', ExpiryRange.quarter);
      expect(c.buckets.length, 16);
      final r = ExpiryRange.quarter;
      expect(c.buckets[r.todayBucket].batches, 3); // today, +3, +3 = week 1
      expect(c.buckets[r.todayBucket + 2].units, 6); // +20 days = week 3
    });

    test('headline totals are exact', () async {
      final h = await store.headline('shop1');
      expect(h.expiredBatches, 2);
      expect(h.expiredUnits, 7);
      expect(h.expiredCost, 5 * 10 + 2 * 10);
      expect(h.weekBatches, 3);
      expect(h.weekUnits, 8);
    });

    test('chip counts', () async {
      final c = await store.counts('shop1');
      expect(c.all, 7);
      expect(c.expired, 2);
      expect(c.week, 3);
      expect(c.month, 4);
    });

    test(
      'categories: one grouped query, sorted, with the uncategorised',
      () async {
        final r = await store.categories(
          'shop1',
          ExpiryRange.month,
          byCost: true,
        );
        expect(r.first.name, 'Dairy');
        // Upcoming only: the 7 already-expired units (cost 70) are the
        // headline's figure, not a "next 30 days" category.
        expect(r.first.cost, 3 * 20 + 4 * 20 + 6 * 10);
        expect(r.last.id, isNull);
        final byUnits = await store.categories(
          'shop1',
          ExpiryRange.month,
          byCost: false,
          limit: 1,
        );
        expect(byUnits.length, 1);
      },
    );

    test(
      'category breakdown reconciles with the chart ahead of today',
      () async {
        final chart = await store.chart('shop1', ExpiryRange.month);
        final ahead = chart.buckets
            .skip(ExpiryRange.month.todayBucket)
            .fold<double>(0, (a, b) => a + b.cost);
        final cats = await store.categories(
          'shop1',
          ExpiryRange.month,
          byCost: true,
          limit: 50,
        );
        expect(cats.fold<double>(0, (a, r) => a + r.cost), ahead);
        final h = await store.headline('shop1');
        // Expired + upcoming = the whole chart: nothing counted twice.
        expect(h.expiredCost + ahead, chart.cost);
      },
    );

    test('batchOnHand reads a batch fresh; a gone batch is 0', () async {
      expect(await store.batchOnHand('b-old'), 5);
      expect(await store.batchOnHand('nope'), 0);
    });

    test('day boundaries: yesterday expired, today and +30 edge', () async {
      expect(store.today, '2026-06-15');
      expect(store.plus(-1), '2026-06-14');
      expect(store.plus(30), '2026-07-15'); // exclusive upper edge
      expect(store.plus(200), '2027-01-01');
    });

    test('the business day, not the device day, decides "today"', () async {
      // 23:30 UTC on the 15th is already the 16th in Khartoum (UTC+2).
      final instant = DateTime.utc(2026, 6, 15, 23, 30);
      final wall = businessWallNowOf(
        BusinessClock(timezone: () => 'Africa/Khartoum', now: () => instant),
      );
      final s = ExpiryReportStore(db: odb, clock: wall, instant: () => instant);
      expect(s.today, '2026-06-16');
      // Same instant for a UTC business is still the 15th.
      final u = ExpiryReportStore(
        db: odb,
        clock: businessWallNowOf(
          BusinessClock(timezone: () => 'UTC', now: () => instant),
        ),
        instant: () => instant,
      );
      expect(u.today, '2026-06-15');
    });

    test('forecast reads only the soonest batches and uses sales', () async {
      // 30 units sold in the last 30 days of p2 = 1 a day.
      await db.insert('sales', {
        'id': 's1',
        'shop_id': 'shop1',
        'status': 'completed',
        'subtotal': '0',
        'discount': '0',
        'tax_amount': '0',
        'net_amount': '0',
        'occurred_at': _today
            .subtract(const Duration(days: 5))
            .toUtc()
            .toIso8601String(),
        'sync_state': 'synced',
      });
      await db.insert('sale_items', {
        'id': 'i1',
        'sale_id': 's1',
        'product_id': 'p2',
        'quantity': '30',
        'unit_price': '1',
        'line_total': '30',
      });
      final f = await store.forecast('shop1', ExpiryRange.month);
      // Soonest first: today (p2, 0 days), +3 (p2), +3 (p3), +20 (p1).
      expect(f.map((e) => e.batch.id), ['b-today', 'b-3', 'b-3b', 'b-20']);
      expect(f[0].willSell, 0); // 0 days left
      expect(f[1].perDay, 1);
      expect(f[1].willSell, 3); // 3 days x 1/day, qty 4
      expect(f[1].willExpire, 1);
      expect(f[2].noSales, isTrue);
      expect(f[2].willExpire, 1);
    });

    test('forecast is capped at 20 batches', () async {
      for (var i = 0; i < 40; i++) {
        await batch('f$i', 'p${4 + i % 20}', 2 + i % 5, 1);
      }
      final f = await store.forecast('shop1', ExpiryRange.month);
      expect(f.length, ExpiryReportStore.forecastLimit);
    });

    test('keyset pages cover every batch once, in date order', () async {
      await db.update('stock', {'quantity': 500});
      for (var i = 0; i < 100; i++) {
        await batch('k$i', 'p${4 + i % 20}', 1 + i % 30, 1);
      }
      final seen = <String>[];
      Object? after;
      var guard = 0;
      while (guard++ < 20) {
        final p = await store.batchesPage('shop1', BatchFilter.all, after, 25);
        seen.addAll(p.rows.map((r) => r.id));
        if (p.end) break;
        after = p.next;
      }
      expect(seen.toSet().length, seen.length);
      expect(seen.length, 107);
      final dates = [
        for (final id in seen)
          (await db.query(
                'expiry_batches',
                where: 'id = ?',
                whereArgs: [id],
              )).first['expiry_date']
              as String,
      ];
      expect([...dates]..sort(), dates);
    });

    test('filters and search', () async {
      final expired = await store.batchesPage(
        'shop1',
        BatchFilter.expired,
        null,
        40,
      );
      expect(expired.rows.map((r) => r.id), ['b-old', 'b-yest']);
      final week = await store.batchesPage('shop1', BatchFilter.week, null, 40);
      expect(week.rows.length, 3);
      final hits = await store.searchPage(
        'shop1',
        BatchFilter.all,
        'Item 0002',
        null,
        40,
      );
      expect(hits.rows.map((r) => r.id).toSet(), {'b-today', 'b-3'});
      final none = await store.searchPage(
        'shop1',
        BatchFilter.all,
        'nothing',
        null,
        40,
      );
      expect(none.rows, isEmpty);
    });

    test('scrub list holds one bar', () async {
      final rows = await store.bucketBatches('shop1', ExpiryRange.month, 9);
      expect(rows.map((r) => r.id).toSet(), {'b-3', 'b-3b'});
      final earlier = await store.bucketBatches('shop1', ExpiryRange.month, 0);
      expect(earlier.single.id, 'b-old');
    });
  });

  test('product changes reach the batches through the triggers', () async {
    Future<double> cost() async =>
        (await store.chart('shop1', ExpiryRange.month)).cost;
    final before = await cost();
    await db.update(
      'products',
      {'cost_price': 100},
      where: 'id = ?',
      whereArgs: ['p2'],
    );
    expect(await cost(), greaterThan(before)); // p2 batches cost more now
    await db.update(
      'products',
      {'is_active': 0},
      where: 'id = ?',
      whereArgs: ['p2'],
    );
    final h = await store.headline('shop1');
    expect(h.weekBatches, 1); // only p3's batch is left in the week
    await db.delete('products', where: 'id = ?', whereArgs: ['p3']);
    expect((await store.headline('shop1')).weekBatches, 0);
    // A REPLACE of the product row (sync) brings its batches back.
    await db.insert('products', {
      'id': 'p2',
      'name': 'Item 0002',
      'json': '{}',
      'cost_price': 5,
      'is_active': 1,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    expect((await store.headline('shop1')).weekBatches, 2); // p2's two
  });

  group('cubits', () {
    test('report loads, switches range, scrubs and closes cleanly', () async {
      final changes = StreamController<Set<String>>.broadcast();
      final c = ExpiryReportCubit(
        store: store,
        shopId: 'shop1',
        byCost: true,
        changes: changes.stream,
        refreshDebounce: const Duration(milliseconds: 5),
      );
      await _settle();
      expect(c.state.status, ExpiryReportStatus.ready);
      expect(c.chart!.range, ExpiryRange.month);
      expect(c.headline.expiredBatches, 2);
      expect(c.categories, isNotEmpty);
      expect(c.tips.first.kind, ExpiryTipKind.removeExpired);
      // "Do first" never lists a product that will sell out in time.
      expect(c.tips.skip(1).every((t) => t.forecast!.willExpire > 0), isTrue);
      expect(c.counts.all, (await store.counts('shop1')).all);

      c.setRange(ExpiryRange.quarter);
      await _settle();
      expect(c.chart!.range, ExpiryRange.quarter);

      c.setRange(ExpiryRange.month);
      await _settle();
      c.scrubTo(9);
      expect(c.state.scrub, 9);
      await _settle();
      c.scrubTo(null);
      expect(c.state.scrub, isNull);

      // A change of the expiry table refreshes (debounced).
      await batch('late', 'p5', 1, 8);
      final before = c.state.data;
      changes.add({'expiry_batches'});
      await _settle();
      expect(c.state.data, greaterThan(before));
      changes.add({'customers'}); // not ours: no reload
      final now = c.state.data;
      await _settle();
      expect(c.state.data, now);

      await c.close();
      expect(changes.hasListener, isFalse);
      await changes.close();
    });

    test('a shop with nothing still answers', () async {
      final c = ExpiryReportCubit(store: store, shopId: 'empty', byCost: false);
      await _settle();
      expect(c.state.status, ExpiryReportStatus.ready);
      expect(c.chart!.batches, 0);
      expect(c.tips, isEmpty);
      await c.close();
    });

    test('"Do first" has one row per product, quantities added', () async {
      await batch('two-1', 'p9', 2, 5);
      await batch('two-2', 'p9', 6, 7);
      final c = ExpiryReportCubit(store: store, shopId: 'shop1', byCost: true);
      await _settle();
      final mine = c.tips
          .where((t) => t.forecast?.batch.product.id == 'p9')
          .toList();
      expect(mine, hasLength(1));
      expect(mine.single.forecast!.qty, 12);
      expect(mine.single.forecast!.willExpire, 12); // p9 never sold
      expect(mine.single.forecast!.daysLeft, 2);
      await c.close();
    });

    test('a date months away is still listed and counted', () async {
      await batch('far', 'p9', 182, 3);
      expect((await store.counts('shop1', productId: 'p9')).all, 1);
      final page = await store.batchesPage(
        'shop1',
        BatchFilter.all,
        null,
        40,
        productId: 'p9',
      );
      expect(page.rows.single.id, 'far');
    });

    test('one product lists and counts only its own batches', () async {
      await batch('mine-1', 'p7', 3, 2);
      await batch('mine-2', 'p7', 20, 4);
      await batch('other', 'p8', 3, 9);
      final page = await store.batchesPage(
        'shop1',
        BatchFilter.all,
        null,
        40,
        productId: 'p7',
      );
      expect(page.rows.map((r) => r.id), ['mine-1', 'mine-2']);
      expect((await store.counts('shop1', productId: 'p7')).all, 2);
      expect((await store.counts('shop1', productId: 'p7')).week, 1);
    });

    test('batches cubit pages, filters and searches', () async {
      await db.update('stock', {'quantity': 500});
      for (var i = 0; i < 100; i++) {
        await batch('k$i', 'p${4 + i % 20}', 1 + i % 30, 1);
      }
      final c = ExpiryBatchesCubit(
        store: store,
        shopId: 'shop1',
        maxPages: 3,
        pageSize: 20,
      );
      await _settle();
      expect(c.state.counts.all, 107);
      expect(c.state.counts.expired, 2);
      expect(c.itemAt(0), isNotNull);
      for (var p = 1; p < 6; p++) {
        c.itemAt(p * 20);
        await _settle();
        expect(c.loadedPages, lessThanOrEqualTo(3));
      }
      c.setFilter(BatchFilter.expired);
      await _settle();
      expect(c.itemCount, 2);
      c.setFilter(BatchFilter.all);
      c.setQuery('Item 0002');
      await _settle();
      expect(c.itemAt(0)!.product.name, 'Item 0002');
      await c.close();
    });
  });
}
