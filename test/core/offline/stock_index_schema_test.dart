import 'package:amana_pos/core/offline/offline_db.dart';
import 'package:amana_pos/core/offline/stock_index_schema.dart';
import 'package:amana_pos/features/inventory/data/local/stock_list_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../features/inventory/stock_test_db.dart';

Future<List<int>> _brute(Database db) async {
  final r = await db.rawQuery('''
    SELECT
      SUM(CASE WHEN p.track_inventory = 1 AND p.is_active = 1 THEN 1 ELSE 0 END) AS a,
      SUM(CASE WHEN p.track_inventory = 1 AND p.is_active = 1
               AND s.quantity > 0 AND s.quantity <= p.min_level THEN 1 ELSE 0 END) AS l,
      SUM(CASE WHEN p.track_inventory = 1 AND p.is_active = 1
               AND s.quantity <= 0 THEN 1 ELSE 0 END) AS o
    FROM stock s JOIN products p ON p.id = s.product_id
    WHERE s.shop_id = 'shop1'
  ''');
  return [
    for (final k in ['a', 'l', 'o']) (r.first[k] as int?) ?? 0,
  ];
}

Future<void> _expectCounts(OfflineDb odb, Database db) async {
  final c = await StockListStore(db: odb).counts('shop1');
  expect([c.all, c.low, c.out], await _brute(db));
}

void main() {
  test(
    'counters equal a brute-force count after every kind of write',
    () async {
      final (odb, db) = await openStockDb(400);
      await _expectCounts(odb, db);
      final c0 = await StockListStore(db: odb).counts('shop1');
      expect((c0.all, c0.low, c0.out), (400, 20, 20));

      // Sale: a product goes low then out.
      await db.update(
        'stock',
        {'quantity': 8},
        where: 'product_id = ?',
        whereArgs: ['p1'],
      );
      await _expectCounts(odb, db);
      await db.update(
        'stock',
        {'quantity': 0},
        where: 'product_id = ?',
        whereArgs: ['p1'],
      );
      await _expectCounts(odb, db);
      // Restock out -> fine.
      await db.update(
        'stock',
        {'quantity': 40},
        where: 'product_id = ?',
        whereArgs: ['p20'],
      );
      await _expectCounts(odb, db);
      // Min level raised: more products are low.
      await db.update(
        'products',
        {'min_level': 60},
        where: 'id IN (?, ?, ?)',
        whereArgs: ['p2', 'p3', 'p4'],
      );
      await _expectCounts(odb, db);
      // Untracked, deactivated, deleted products leave the lists.
      await db.update(
        'products',
        {'track_inventory': 0},
        where: 'id = ?',
        whereArgs: ['p10'],
      );
      await db.update(
        'products',
        {'is_active': 0},
        where: 'id = ?',
        whereArgs: ['p30'],
      );
      await db.delete('products', where: 'id = ?', whereArgs: ['p40']);
      await _expectCounts(odb, db);
      // Stock row removed and inserted again (and replaced).
      await db.delete('stock', where: 'product_id = ?', whereArgs: ['p50']);
      await db.insert('stock', {
        'id': 'sx',
        'product_id': 'p50',
        'shop_id': 'shop1',
        'quantity': 1,
        'base_quantity': '1',
        'json': '{}',
      });
      await db.insert('stock', {
        'id': 'sx',
        'product_id': 'p50',
        'shop_id': 'shop1',
        'quantity': 2,
        'base_quantity': '2',
        'json': '{}',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      await _expectCounts(odb, db);
      // Product row replaced (the pull applier does this).
      await db.insert('products', {
        'id': 'p60',
        'name': 'Renamed',
        'sku': 'S',
        'barcode': 'B',
        'price': '1',
        'stock_level': 0,
        'json': '{}',
        'track_inventory': 1,
        'is_active': 1,
        'min_level': 100,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      await _expectCounts(odb, db);
      // Rebuilding from scratch gives the same numbers.
      final before = await StockListStore(db: odb).counts('shop1');
      await StockIndexSchema.rebuildStock(db);
      expect(await StockListStore(db: odb).counts('shop1'), before);
      await db.delete('stock');
      await _expectCounts(odb, db);
      await db.close();
    },
  );

  test('expiring counts only batches inside their alert window', () async {
    final (odb, db) = await openStockDb(10);
    final store = StockListStore(db: odb, clock: () => DateTime(2026, 6, 15));
    Future<void> batch(String id, String alert, double q) =>
        db.insert('expiry_batches', {
          'id': id,
          'shop_id': 'shop1',
          'product_id': 'p1',
          'expiry_date': '2026-07-01',
          'alert_date': alert,
          'quantity': q,
        });
    await batch('a', '2026-06-01', 3);
    await batch('b', '2026-06-15', 1);
    await batch('c', '2026-06-16', 1);
    await batch('d', '2026-06-01', 0);
    expect((await store.counts('shop1')).expiring, 2);
    await db.update(
      'expiry_batches',
      {'quantity': 0},
      where: 'id = ?',
      whereArgs: ['a'],
    );
    expect((await store.counts('shop1')).expiring, 1);
    final page = await store.expiringPage('shop1', null, 40);
    expect(page.rows.length, 1);
    await db.close();
  });

  test('v17 upgrade adds and backfills the columns, and is repeatable', () async {
    sqfliteFfiInit();
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(singleInstance: false),
    );
    await db.execute(
      'CREATE TABLE products (id TEXT PRIMARY KEY, name TEXT, sku TEXT, barcode TEXT, json TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE stock (id TEXT PRIMARY KEY, product_id TEXT NOT NULL, shop_id TEXT NOT NULL, quantity REAL NOT NULL DEFAULT 0, json TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE synced_entities (entity TEXT, id TEXT, json TEXT, PRIMARY KEY(entity, id))',
    );
    await db.insert('products', {
      'id': 'a',
      'name': 'A',
      'json': '{"track_inventory":true,"min_stock_level":"5"}',
    });
    await db.insert('products', {
      'id': 'b',
      'name': 'B',
      'json': '{"track_inventory":false}',
    });
    await db.insert('stock', {
      'id': 'sa',
      'product_id': 'a',
      'shop_id': 's',
      'quantity': 4,
      'json': '{}',
    });
    await db.insert('stock', {
      'id': 'sb',
      'product_id': 'b',
      'shop_id': 's',
      'quantity': 0,
      'json': '{}',
    });
    await db.insert('synced_entities', {
      'entity': 'expiry_batch',
      'id': 'e1',
      'json':
          '{"product":"a","shop":"s","quantity":"2","expiry_date":"2026-07-01"}',
    });
    await StockIndexSchema.create(db);
    await StockIndexSchema.create(db);
    final r = await db.query('stock', orderBy: 'id');
    expect([r[0]['listed'], r[0]['needs']], [1, 1]);
    expect([r[1]['listed'], r[1]['needs']], [0, 0]);
    final c = await db.query('stock_counts');
    expect(
      [c.single['listed_n'], c.single['needs_n'], c.single['out_n']],
      [1, 1, 0],
    );
    expect(
      (await db.query('expiry_batches')).single['alert_date'],
      '2026-06-24',
    );
    await db.close();
  });

  test('v18 upgrade adds and backfills the unit cost, adds the date index', () async {
    sqfliteFfiInit();
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(singleInstance: false),
    );
    await db.execute(
      'CREATE TABLE products (id TEXT PRIMARY KEY, name TEXT, category_id TEXT, is_active INTEGER NOT NULL DEFAULT 1, json TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE expiry_batches (id TEXT PRIMARY KEY, shop_id TEXT NOT NULL, '
      'product_id TEXT NOT NULL, expiry_date TEXT NOT NULL, '
      'alert_date TEXT NOT NULL, quantity REAL NOT NULL DEFAULT 0)',
    );
    await db.insert('products', {
      'id': 'a',
      'name': 'A',
      'category_id': 'c1',
      'json': '{"cost_price":"12.50"}',
    });
    await db.insert('products', {'id': 'b', 'name': 'B', 'json': '{}'});
    await db.insert('expiry_batches', {
      'id': 'e1',
      'shop_id': 's',
      'product_id': 'a',
      'expiry_date': '2026-07-01',
      'alert_date': '2026-06-24',
      'quantity': 2,
    });
    await StockIndexSchema.upgradeToV18(db);
    await StockIndexSchema.upgradeToV18(db); // repeatable
    final e = (await db.query('expiry_batches')).single;
    expect([e['unit_cost'], e['category_id'], e['active']], [12.5, 'c1', 1]);
    // The triggers keep the copy in step.
    await db.update(
      'products',
      {'cost_price': 20},
      where: 'id = ?',
      whereArgs: ['a'],
    );
    expect((await db.query('expiry_batches')).single['unit_cost'], 20);
    final r = await db.query('products', orderBy: 'id');
    expect(r[0]['cost_price'], 20); // after the trigger update above
    expect(r[1]['cost_price'], 0);
    final idx = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'index' AND name = 'idx_expiry_date'",
    );
    expect(idx, isNotEmpty);
    await db.close();
  });

  test('schema version is bumped', () {
    expect(OfflineDb.schemaVersion, 19);
  });
}
