import 'dart:convert';

import 'package:sqflite/sqflite.dart';

/// Columns of `products` that mirror what the stock screens filter on, so
/// SQL can page and count without decoding json.
class ProductDerived {
  const ProductDerived._();

  static Map<String, Object?> columnsOf(Map<String, dynamic> j) {
    final raw = j['min_stock_level'];
    final min = raw is num
        ? raw.toDouble()
        : raw is String
        ? (double.tryParse(raw.trim()) ?? 0)
        : 0.0;
    final c = j['cost_price'];
    final cost = c is num
        ? c.toDouble()
        : c is String
        ? (double.tryParse(c.trim()) ?? 0)
        : 0.0;
    return {
      'track_inventory': j['track_inventory'] == true ? 1 : 0,
      'is_active': j['is_active'] == false ? 0 : 1,
      'min_level': min,
      'cost_price': cost,
    };
  }
}

/// v17: indexed, counter-backed stock lists for any catalog size.
///
/// - `products.track_inventory / is_active / min_level`: derived from the
///   json by the Dart writers ([ProductDerived]).
/// - `stock.pname / psku / pbarcode / listed / needs`: derived from the
///   product row by SQL triggers, so every write path (sync appliers, local
///   writer, conflict service, stash restore) keeps them right.
/// - `products.cost_price`: unit cost as a number (v18), so the expiry report
///   can sum cost in SQL without decoding json.
/// - `stock_counts`: per shop number of listed and needs-attention rows,
///   maintained by triggers (O(1) chip counts).
class StockIndexSchema {
  const StockIndexSchema._();

  static const String _derivePart =
      'pname = (SELECT name FROM products WHERE id = NEW.product_id), '
      'psku = (SELECT sku FROM products WHERE id = NEW.product_id), '
      'pbarcode = (SELECT barcode FROM products WHERE id = NEW.product_id), '
      'listed = COALESCE((SELECT 1 FROM products WHERE id = NEW.product_id '
      'AND track_inventory = 1 AND is_active = 1), 0), '
      'needs = COALESCE((SELECT CASE WHEN NEW.quantity <= 0 THEN 2 ELSE 1 END '
      'FROM products WHERE id = NEW.product_id '
      'AND track_inventory = 1 AND is_active = 1 '
      'AND (NEW.quantity <= 0 OR NEW.quantity <= min_level)), 0)';

  static const String _fromProduct =
      'pname = NEW.name, psku = NEW.sku, pbarcode = NEW.barcode, '
      'listed = CASE WHEN NEW.track_inventory = 1 AND NEW.is_active = 1 '
      'THEN 1 ELSE 0 END, '
      'needs = CASE WHEN NEW.track_inventory = 1 AND NEW.is_active = 1 '
      'AND quantity <= 0 THEN 2 WHEN NEW.track_inventory = 1 '
      'AND NEW.is_active = 1 AND quantity <= NEW.min_level THEN 1 ELSE 0 END';

  static Future<bool> _hasColumn(
    DatabaseExecutor db,
    String table,
    String column,
  ) async {
    final cols = await db.rawQuery('PRAGMA table_info($table)');
    return cols.any((c) => c['name'] == column);
  }

  static Future<bool> _hasTable(DatabaseExecutor db, String table) async =>
      (await db.rawQuery('PRAGMA table_info($table)')).isNotEmpty;

  /// Idempotent. Safe on a fresh database, an upgraded one and a re-run.
  static Future<void> create(DatabaseExecutor db) async {
    if (!await _hasTable(db, 'products') || !await _hasTable(db, 'stock')) {
      return;
    }
    final fresh = !await _hasColumn(db, 'products', 'track_inventory');
    if (fresh) {
      await db.execute(
        'ALTER TABLE products ADD COLUMN track_inventory '
        'INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE products ADD COLUMN is_active '
        'INTEGER NOT NULL DEFAULT 1',
      );
      await db.execute(
        'ALTER TABLE products ADD COLUMN min_level REAL NOT NULL DEFAULT 0',
      );
    }
    final costAdded = await _addCostColumn(db);
    for (final c in const ['pname', 'psku', 'pbarcode']) {
      if (!await _hasColumn(db, 'stock', c)) {
        await db.execute('ALTER TABLE stock ADD COLUMN $c TEXT COLLATE NOCASE');
      }
    }
    for (final c in const ['listed', 'needs']) {
      if (!await _hasColumn(db, 'stock', c)) {
        await db.execute(
          'ALTER TABLE stock ADD COLUMN $c INTEGER NOT NULL DEFAULT 0',
        );
      }
    }
    await db.execute('''
      CREATE TABLE IF NOT EXISTS stock_counts (
        shop_id TEXT PRIMARY KEY,
        listed_n INTEGER NOT NULL DEFAULT 0,
        needs_n INTEGER NOT NULL DEFAULT 0,
        out_n INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS expiry_batches (
        id TEXT PRIMARY KEY,
        shop_id TEXT NOT NULL,
        product_id TEXT NOT NULL,
        expiry_date TEXT NOT NULL,
        alert_date TEXT NOT NULL,
        quantity REAL NOT NULL DEFAULT 0,
        unit_cost REAL NOT NULL DEFAULT 0,
        category_id TEXT,
        active INTEGER NOT NULL DEFAULT 1,
        on_hand REAL NOT NULL DEFAULT 0,
        written_off REAL NOT NULL DEFAULT 0
      )
    ''');
    final expiryCols = await _addExpiryColumns(db);
    await _addShelfColumns(db);

    // Triggers off while backfilling, then rebuilt.
    await dropTriggers(db);
    if (fresh) {
      await _backfillProducts(db);
    } else if (costAdded) {
      await _backfillCost(db);
    }
    await rebuildStock(db);
    if (expiryCols) await _backfillExpiryDenorm(db);
    final expiryNew = (await db.rawQuery(
      'SELECT 1 FROM expiry_batches LIMIT 1',
    )).isEmpty;
    if (expiryNew && await _hasTable(db, 'synced_entities')) {
      await _backfillExpiry(db);
    }
    await createIndexes(db);
    await createTriggers(db);
    await recomputeShelf(db);
  }

  static Future<bool> _addCostColumn(DatabaseExecutor db) async {
    if (await _hasColumn(db, 'products', 'cost_price')) return false;
    await db.execute(
      'ALTER TABLE products ADD COLUMN cost_price REAL NOT NULL DEFAULT 0',
    );
    return true;
  }

  /// v18: the unit cost of products and the denormalised cost / category /
  /// active flag of expiry batches (so the report sums them from one covering
  /// index), plus the triggers that keep them right. Light and idempotent
  /// (no stock rebuild).
  static Future<void> upgradeToV18(DatabaseExecutor db) async {
    if (await _hasTable(db, 'products') && await _addCostColumn(db)) {
      await _backfillCost(db);
    }
    if (await _hasTable(db, 'expiry_batches')) {
      if (await _addExpiryColumns(db)) await _backfillExpiryDenorm(db);
      await _addShelfColumns(db);
      await db.execute('DROP INDEX IF EXISTS idx_expiry_date');
      await db.execute('DROP INDEX IF EXISTS idx_expiry_alert');
      await db.execute(_expiryDateIndex);
      await db.execute(_expiryAlertIndex);
      if (await _hasTable(db, 'products')) await createExpiryTriggers(db);
    }
  }

  /// True when the columns had to be added (the rows need a backfill).
  static Future<bool> _addExpiryColumns(DatabaseExecutor db) async {
    if (await _hasColumn(db, 'expiry_batches', 'unit_cost')) return false;
    await db.execute(
      'ALTER TABLE expiry_batches ADD COLUMN unit_cost REAL NOT NULL DEFAULT 0',
    );
    await db.execute('ALTER TABLE expiry_batches ADD COLUMN category_id TEXT');
    await db.execute(
      'ALTER TABLE expiry_batches ADD COLUMN active INTEGER NOT NULL DEFAULT 1',
    );
    return true;
  }

  /// Copies cost, category and active of each batch's product. A batch whose
  /// product is missing is not active.
  static Future<void> _backfillExpiryDenorm(DatabaseExecutor db) async {
    if (!await _hasTable(db, 'products')) return;
    await db.execute('''
      UPDATE expiry_batches SET
        unit_cost = COALESCE((SELECT cost_price FROM products
          WHERE id = expiry_batches.product_id), 0),
        category_id = (SELECT category_id FROM products
          WHERE id = expiry_batches.product_id),
        active = COALESCE((SELECT is_active FROM products
          WHERE id = expiry_batches.product_id), 0)
    ''');
  }

  // ---- what is still on the shelf (v19) ----
  //
  // A batch keeps the quantity that was received; nothing on the server
  // lowers it. `on_hand` is what the phone works out is left: the shop's
  // stock fills the newest batches first, so the oldest are the ones sold or
  // removed. `written_off` is what has left an expired batch for good: removed
  // by hand, or emptied by a stock DECREASE. Stock added later without a date
  // must not bring it back. Only a decrease retires, so a sync that delivers a
  // batch before its stock hides nothing.

  static Future<void> _addShelfColumns(DatabaseExecutor db) async {
    if (!await _hasColumn(db, 'expiry_batches', 'on_hand')) {
      await db.execute(
        'ALTER TABLE expiry_batches ADD COLUMN on_hand REAL NOT NULL DEFAULT 0',
      );
    }
    if (!await _hasColumn(db, 'expiry_batches', 'written_off')) {
      await db.execute(
        'ALTER TABLE expiry_batches ADD COLUMN written_off '
        'REAL NOT NULL DEFAULT 0',
      );
    }
  }

  /// A correlated sum, not a window function: old Android SQLite has none.
  /// A shop with no stock row yet keeps the received quantity.
  static const String _onHand =
      'on_hand = ROUND(MAX(0, MIN(quantity - written_off, '
      'COALESCE((SELECT MAX(0, s.quantity) FROM stock s '
      'WHERE s.product_id = expiry_batches.product_id '
      'AND s.shop_id = expiry_batches.shop_id), 1e12) - '
      'COALESCE((SELECT SUM(MAX(0, o.quantity - o.written_off)) '
      'FROM expiry_batches o '
      'WHERE o.product_id = expiry_batches.product_id '
      'AND o.shop_id = expiry_batches.shop_id '
      'AND (o.quantity > o.written_off OR o.on_hand > 0) '
      'AND (o.expiry_date > expiry_batches.expiry_date OR '
      '(o.expiry_date = expiry_batches.expiry_date '
      'AND o.id > expiry_batches.id))), 0))), 3)';

  /// Batches that can still hold something. Written-off ones are skipped (and
  /// left out of the index), so years of old batches cost nothing.
  static const String _live = '(quantity > written_off OR on_hand > 0)';

  /// A new row starts at 0, so it is live from its quantity.
  static String _recompute(String row) =>
      'UPDATE expiry_batches SET $_onHand '
      'WHERE product_id = $row.product_id AND shop_id = $row.shop_id '
      'AND $_live';

  static String _retire(String row) =>
      'UPDATE expiry_batches SET written_off = quantity '
      'WHERE product_id = $row.product_id AND shop_id = $row.shop_id '
      'AND $_live AND quantity > written_off AND on_hand <= 0 '
      "AND expiry_date < date('now', 'localtime') "
      'AND $row.quantity < OLD.quantity';

  static const _shelfTriggers = [
    'trg_stock_shelf_ai',
    'trg_stock_shelf_au',
    'trg_batch_shelf_ai',
    'trg_batch_shelf_au',
    'trg_batch_shelf_ad',
    'trg_outbox_batch_au',
    'trg_outbox_batch_ad',
    'trg_outbox_stock_rejected',
    'trg_outbox_stock_dropped',
    'trg_outbox_stock_done',
  ];

  static Future<void> createShelfTriggers(DatabaseExecutor db) async {
    for (final t in _shelfTriggers) {
      await db.execute('DROP TRIGGER IF EXISTS $t');
    }
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_expiry_shelf '
      'ON expiry_batches(product_id, shop_id, expiry_date, id) WHERE $_live',
    );
    // What each not-yet-accepted remove wrote off.
    await db.execute(
      'CREATE TABLE IF NOT EXISTS batch_writeoffs ('
      'mutation TEXT NOT NULL, batch_id TEXT NOT NULL, quantity REAL NOT NULL)',
    );
    // No trigger on a stock delete: a REPLACE deletes first, and forgetting
    // the figures there would bring sold batches back.
    await db.execute(
      'CREATE TRIGGER trg_stock_shelf_ai AFTER INSERT ON stock BEGIN '
      '${_recompute('NEW')}; END',
    );
    await db.execute(
      'CREATE TRIGGER trg_stock_shelf_au AFTER UPDATE OF quantity ON stock '
      'BEGIN ${_recompute('NEW')}; ${_retire('NEW')}; END',
    );
    await db.execute(
      'CREATE TRIGGER trg_batch_shelf_ai AFTER INSERT ON expiry_batches '
      'BEGIN ${_recompute('NEW')}; END',
    );
    await db.execute(
      'CREATE TRIGGER trg_batch_shelf_au AFTER UPDATE OF quantity, '
      'expiry_date, product_id, shop_id, written_off ON expiry_batches '
      'BEGIN ${_recompute('OLD')}; ${_recompute('NEW')}; END',
    );
    await db.execute(
      'CREATE TRIGGER trg_batch_shelf_ad AFTER DELETE ON expiry_batches '
      'BEGIN ${_recompute('OLD')}; END',
    );
    // A dated add that will never reach the server takes its temporary
    // batch with it.
    if (await _hasTable(db, 'outbox')) {
      await db.execute(
        'CREATE TRIGGER trg_outbox_batch_au AFTER UPDATE OF status ON outbox '
        "WHEN NEW.status = 'rejected' BEGIN DELETE FROM expiry_batches "
        "WHERE id = '$localBatchPrefix' || NEW.entity_id; END",
      );
      await db.execute(
        'CREATE TRIGGER trg_outbox_batch_ad AFTER DELETE ON outbox '
        "WHEN OLD.status != 'done' BEGIN DELETE FROM expiry_batches "
        "WHERE id = '$localBatchPrefix' || OLD.entity_id; END",
      );
      // A remove the server refuses, or the person discards, gives back what
      // it wrote off, and nothing else.
      String giveBack(String row) =>
          'UPDATE expiry_batches SET written_off = MAX(0, written_off - '
          'COALESCE((SELECT SUM(w.quantity) FROM batch_writeoffs w '
          'WHERE w.mutation = $row.entity_id AND w.batch_id = expiry_batches.id), 0)) '
          'WHERE id IN (SELECT batch_id FROM batch_writeoffs '
          'WHERE mutation = $row.entity_id); '
          'DELETE FROM batch_writeoffs WHERE mutation = $row.entity_id';
      await db.execute(
        'CREATE TRIGGER trg_outbox_stock_rejected AFTER UPDATE OF status '
        "ON outbox WHEN NEW.status = 'rejected' AND NEW.entity = 'stock' "
        'BEGIN ${giveBack('NEW')}; END',
      );
      await db.execute(
        'CREATE TRIGGER trg_outbox_stock_dropped AFTER DELETE ON outbox '
        "WHEN OLD.status != 'done' AND OLD.entity = 'stock' "
        'BEGIN ${giveBack('OLD')}; END',
      );
      await db.execute(
        'CREATE TRIGGER trg_outbox_stock_done AFTER UPDATE OF status '
        "ON outbox WHEN NEW.status = 'done' AND NEW.entity = 'stock' "
        'BEGIN DELETE FROM batch_writeoffs WHERE mutation = NEW.entity_id; END',
      );
    }
  }

  static Future<void> recomputeShelf(DatabaseExecutor db) =>
      db.execute('UPDATE expiry_batches SET $_onHand');

  /// v19: `on_hand` and the report indexes over it.
  static Future<void> upgradeToV19(DatabaseExecutor db) async {
    if (!await _hasTable(db, 'expiry_batches') ||
        !await _hasTable(db, 'stock')) {
      return;
    }
    await _addShelfColumns(db);
    await db.execute('DROP INDEX IF EXISTS idx_expiry_date');
    await db.execute('DROP INDEX IF EXISTS idx_expiry_alert');
    await db.execute(_expiryDateIndex);
    await db.execute(_expiryAlertIndex);
    await createShelfTriggers(db);
    await recomputeShelf(db);
    // What had already run out before this update stays gone.
    await db.execute(
      'UPDATE expiry_batches SET written_off = quantity WHERE on_hand <= 0 '
      "AND expiry_date < date('now', 'localtime')",
    );
  }

  /// A manual remove takes the expired units first, oldest first: they are
  /// what a person throws away, even when other stock has no date.
  static Future<void> writeOffExpired(
    DatabaseExecutor db,
    String productId,
    String shopId,
    double quantity, {
    required String mutation,
  }) async {
    final rows = await db.rawQuery(
      'SELECT id, on_hand, quantity, written_off FROM expiry_batches WHERE product_id = ? '
      'AND shop_id = ? AND on_hand > 0 '
      "AND expiry_date < date('now', 'localtime') ORDER BY expiry_date, id",
      [productId, shopId],
    );
    var left = quantity;
    for (final r in rows) {
      if (left <= 0) return;
      final have = (r['on_hand'] as num).toDouble();
      final take = left < have ? left : have;
      // What the batch no longer has: what was sold from it as well.
      final before = (r['written_off'] as num?)?.toDouble() ?? 0;
      final after = (r['quantity'] as num).toDouble() - (have - take);
      await db.insert('batch_writeoffs', {
        'mutation': mutation,
        'batch_id': r['id'],
        'quantity': after - before,
      });
      await db.rawUpdate(
        'UPDATE expiry_batches SET written_off = ? WHERE id = ?',
        [after, r['id']],
      );
      left -= take;
    }
  }

  /// Ids of batches added on this phone that the server has not sent back.
  static const String localBatchPrefix = 'local:';

  static const _expiryTriggers = [
    'trg_products_exp_ai',
    'trg_products_exp_au',
    'trg_products_exp_ad',
  ];

  /// Keep the batch copies of cost, category and active in step with the
  /// product, on every write path (sync appliers, local writer, conflicts).
  static Future<void> createExpiryTriggers(DatabaseExecutor db) async {
    for (final t in _expiryTriggers) {
      await db.execute('DROP TRIGGER IF EXISTS $t');
    }
    const set =
        'UPDATE expiry_batches SET unit_cost = NEW.cost_price, '
        'category_id = NEW.category_id, active = NEW.is_active '
        'WHERE product_id = NEW.id';
    await db.execute(
      'CREATE TRIGGER trg_products_exp_ai AFTER INSERT ON products '
      'BEGIN $set; END',
    );
    await db.execute(
      'CREATE TRIGGER trg_products_exp_au AFTER UPDATE OF cost_price, '
      'category_id, is_active ON products BEGIN $set; END',
    );
    await db.execute(
      'CREATE TRIGGER trg_products_exp_ad AFTER DELETE ON products BEGIN '
      'UPDATE expiry_batches SET active = 0 WHERE product_id = OLD.id; END',
    );
  }

  /// Covering for the Expiring chip count (alert window, active).
  static const String _expiryAlertIndex =
      'CREATE INDEX IF NOT EXISTS idx_expiry_alert '
      'ON expiry_batches(shop_id, alert_date, id, active) WHERE on_hand > 0';

  /// Covering for the report: every aggregate reads the index only.
  static const String _expiryDateIndex =
      'CREATE INDEX IF NOT EXISTS idx_expiry_date ON expiry_batches('
      'shop_id, expiry_date, id, active, on_hand, unit_cost, category_id) '
      'WHERE on_hand > 0';

  static Future<void> _backfillCost(DatabaseExecutor db) async {
    try {
      await db.execute('''
        UPDATE products SET cost_price = CASE WHEN json_valid(json)
          THEN COALESCE(CAST(json_extract(json, '\$.cost_price') AS REAL), 0)
          ELSE 0 END
      ''');
      return;
    } catch (_) {
      // No JSON functions: the per-row path.
    }
    await _backfillProductsDart(db);
  }

  /// Days before the expiry date a batch starts to count as expiring when
  /// the product sets no alert window of its own. The backend default
  /// (`expiry_warning_days`) is 7, the window its own expiry report uses.
  static const int defaultAlertDays = 7;

  /// Re-derives `alert_date` of every batch of [productId] from the product
  /// json [j] (its `expiry_alert_days` changed). One indexed probe when the
  /// product has no batch, which is the common case.
  static Future<void> realignExpiry(
    DatabaseExecutor db,
    String productId,
    Map<String, dynamic> j,
  ) async {
    final has = await db.rawQuery(
      'SELECT 1 FROM expiry_batches WHERE product_id = ? LIMIT 1',
      [productId],
    );
    if (has.isEmpty) return;
    final v = j['expiry_alert_days'];
    final days = v is num && v > 0 ? v.toInt() : defaultAlertDays;
    await db.rawUpdate(
      "UPDATE expiry_batches SET alert_date = date(expiry_date, ?) "
      'WHERE product_id = ?',
      ['-$days days', productId],
    );
  }

  static String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// Mirrors an `expiry_batch` feed row into the indexed `expiry_batches`
  /// table: [json] is the stored feed row, null removes it.
  static Future<void> syncExpiryBatch(
    DatabaseExecutor db,
    String id,
    Map<String, dynamic>? json,
  ) async {
    final date = json?['expiry_date'];
    final product = json?['product'];
    final shop = json?['shop'];
    final qty = double.tryParse('${json?['quantity']}');
    final parsed = date is String ? DateTime.tryParse(date) : null;
    if (json == null ||
        parsed == null ||
        product is! String ||
        shop is! String ||
        qty == null) {
      await db.delete('expiry_batches', where: 'id = ?', whereArgs: [id]);
      return;
    }
    var days = defaultAlertDays;
    final p = await db.query(
      'products',
      columns: ['json'],
      where: 'id = ?',
      whereArgs: [product],
      limit: 1,
    );
    // Cost, category and active come from the same json the product columns
    // are derived from.
    var cost = 0.0;
    String? category;
    var active = 0;
    if (p.isNotEmpty) {
      active = 1;
      try {
        final d = jsonDecode(p.first['json'] as String);
        if (d is Map) {
          final v = d['expiry_alert_days'];
          if (v is num && v > 0) days = v.toInt();
          final derived = ProductDerived.columnsOf(
            Map<String, dynamic>.from(d),
          );
          cost = (derived['cost_price'] as num).toDouble();
          active = derived['is_active'] as int;
          final c = d['category'];
          if (c is String) category = c;
        }
      } on FormatException {
        // defaults
      }
    }
    final day = _day(parsed);
    var writtenOff = 0.0;
    if (!id.startsWith(localBatchPrefix)) {
      final old = await db.query(
        'expiry_batches',
        columns: ['written_off', 'quantity', 'expiry_date'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (old.isEmpty) {
        await db.rawDelete(
          'DELETE FROM expiry_batches WHERE id = (SELECT id FROM '
          'expiry_batches WHERE product_id = ? AND shop_id = ? '
          'AND expiry_date = ? AND quantity = ? '
          "AND id LIKE '$localBatchPrefix%' LIMIT 1)",
          [product, shop, day, qty],
        );
      } else if (old.first['expiry_date'] == day &&
          (old.first['quantity'] as num?)?.toDouble() == qty) {
        writtenOff = (old.first['written_off'] as num?)?.toDouble() ?? 0;
      }
    }
    await db.insert('expiry_batches', {
      'id': id,
      'shop_id': shop,
      'product_id': product,
      'expiry_date': day,
      'written_off': writtenOff,
      'alert_date': _day(parsed.subtract(Duration(days: days))),
      'quantity': qty,
      'unit_cost': cost,
      'category_id': category,
      'active': active,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<void> _backfillExpiry(DatabaseExecutor db) async {
    var after = '';
    while (true) {
      final rows = await db.rawQuery(
        "SELECT id, json FROM synced_entities WHERE entity = 'expiry_batch' "
        'AND id > ? ORDER BY id LIMIT 500',
        [after],
      );
      if (rows.isEmpty) return;
      for (final r in rows) {
        try {
          final d = jsonDecode(r['json'] as String);
          if (d is Map) {
            await syncExpiryBatch(
              db,
              r['id'] as String,
              Map<String, dynamic>.from(d),
            );
          }
        } on FormatException {
          // skip
        }
      }
      after = rows.last['id'] as String;
    }
  }

  static Future<void> createIndexes(DatabaseExecutor db) async {
    const stmts = [
      'CREATE INDEX IF NOT EXISTS idx_stock_attn '
          'ON stock(shop_id, quantity, product_id) WHERE needs > 0',
      'CREATE INDEX IF NOT EXISTS idx_stock_name '
          'ON stock(shop_id, pname, product_id) WHERE listed = 1',
      'CREATE INDEX IF NOT EXISTS idx_stock_psku '
          'ON stock(shop_id, psku, product_id) WHERE listed = 1',
      'CREATE INDEX IF NOT EXISTS idx_stock_pbarcode '
          'ON stock(shop_id, pbarcode, product_id) WHERE listed = 1',
      'CREATE INDEX IF NOT EXISTS idx_products_nc_name '
          'ON products(name COLLATE NOCASE, id) '
          'WHERE track_inventory = 1 AND is_active = 1',
      'CREATE INDEX IF NOT EXISTS idx_products_nc_sku '
          'ON products(sku COLLATE NOCASE, id) '
          'WHERE track_inventory = 1 AND is_active = 1',
      'CREATE INDEX IF NOT EXISTS idx_products_nc_barcode '
          'ON products(barcode COLLATE NOCASE, id) '
          'WHERE track_inventory = 1 AND is_active = 1',
    ];
    for (final s in stmts) {
      await db.execute(s);
    }
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_expiry_product '
      'ON expiry_batches(product_id)',
    );
    await db.execute(_expiryAlertIndex);
    await db.execute(_expiryDateIndex);
    if (await _hasTable(db, 'outbox')) {
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_outbox_entity_op_seq '
        'ON outbox(entity, op, seq)',
      );
    }
  }

  // Note: no `OR IGNORE` inside trigger bodies: the outer statement's
  // conflict clause (REPLACE) overrides it and would reset the counters.
  static const _triggers = [
    'trg_stock_ai',
    'trg_stock_au_qty',
    'trg_stock_au_flags',
    'trg_stock_ad',
    'trg_products_ai',
    'trg_products_au',
    'trg_products_ad',
    'trg_products_exp_ai',
    'trg_products_exp_au',
    'trg_products_exp_ad',
  ];

  static Future<void> dropTriggers(DatabaseExecutor db) async {
    for (final t in [..._triggers, ..._shelfTriggers]) {
      await db.execute('DROP TRIGGER IF EXISTS $t');
    }
  }

  static Future<void> createTriggers(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TRIGGER trg_stock_ai AFTER INSERT ON stock BEGIN
        INSERT INTO stock_counts(shop_id) SELECT NEW.shop_id WHERE NOT EXISTS
          (SELECT 1 FROM stock_counts WHERE shop_id = NEW.shop_id);
        UPDATE stock_counts SET listed_n = listed_n + NEW.listed,
          needs_n = needs_n + (NEW.needs > 0),
          out_n = out_n + (NEW.needs = 2) WHERE shop_id = NEW.shop_id;
        UPDATE stock SET $_derivePart WHERE id = NEW.id;
      END
    ''');
    await db.execute('''
      CREATE TRIGGER trg_stock_au_qty
      AFTER UPDATE OF quantity, product_id ON stock BEGIN
        UPDATE stock SET $_derivePart WHERE id = NEW.id;
      END
    ''');
    await db.execute('''
      CREATE TRIGGER trg_stock_au_flags
      AFTER UPDATE OF listed, needs, shop_id ON stock BEGIN
        INSERT INTO stock_counts(shop_id) SELECT NEW.shop_id WHERE NOT EXISTS
          (SELECT 1 FROM stock_counts WHERE shop_id = NEW.shop_id);
        UPDATE stock_counts SET listed_n = listed_n - OLD.listed,
          needs_n = needs_n - (OLD.needs > 0),
          out_n = out_n - (OLD.needs = 2) WHERE shop_id = OLD.shop_id;
        UPDATE stock_counts SET listed_n = listed_n + NEW.listed,
          needs_n = needs_n + (NEW.needs > 0),
          out_n = out_n + (NEW.needs = 2) WHERE shop_id = NEW.shop_id;
      END
    ''');
    await db.execute('''
      CREATE TRIGGER trg_stock_ad AFTER DELETE ON stock BEGIN
        UPDATE stock_counts SET listed_n = listed_n - OLD.listed,
          needs_n = needs_n - (OLD.needs > 0),
          out_n = out_n - (OLD.needs = 2) WHERE shop_id = OLD.shop_id;
      END
    ''');
    await db.execute('''
      CREATE TRIGGER trg_products_ai AFTER INSERT ON products BEGIN
        UPDATE stock SET $_fromProduct WHERE product_id = NEW.id;
      END
    ''');
    await db.execute('''
      CREATE TRIGGER trg_products_au AFTER UPDATE OF name, sku, barcode,
        track_inventory, is_active, min_level ON products BEGIN
        UPDATE stock SET $_fromProduct WHERE product_id = NEW.id;
      END
    ''');
    await db.execute('''
      CREATE TRIGGER trg_products_ad AFTER DELETE ON products BEGIN
        UPDATE stock SET listed = 0, needs = 0 WHERE product_id = OLD.id;
      END
    ''');
    await createExpiryTriggers(db);
    if (await _hasTable(db, 'expiry_batches')) await createShelfTriggers(db);
  }

  /// Fills the derived product columns from the json: one set-based
  /// statement (the upgrade holds its transaction for seconds, not minutes,
  /// on a huge catalog). Falls back to 500-row Dart batches only where SQLite
  /// has no JSON functions.
  static Future<void> _backfillProducts(DatabaseExecutor db) async {
    try {
      await db.execute('''
        UPDATE products SET
          track_inventory = CASE
            WHEN json_type(json, '\$.track_inventory') = 'true' THEN 1
            ELSE 0 END,
          is_active = CASE
            WHEN json_type(json, '\$.is_active') = 'false' THEN 0
            ELSE 1 END,
          min_level = CASE json_type(json, '\$.min_stock_level')
            WHEN 'integer' THEN json_extract(json, '\$.min_stock_level')
            WHEN 'real' THEN json_extract(json, '\$.min_stock_level')
            WHEN 'text' THEN CAST(
              trim(json_extract(json, '\$.min_stock_level')) AS REAL)
            ELSE 0 END,
          cost_price = COALESCE(
            CAST(json_extract(json, '\$.cost_price') AS REAL), 0)
        WHERE json_valid(json)
      ''');
      return;
    } catch (_) {
      // No JSON functions: the per-row path below.
    }
    await _backfillProductsDart(db);
  }

  static Future<void> _backfillProductsDart(DatabaseExecutor db) async {
    var after = -1;
    while (true) {
      final rows = await db.rawQuery(
        'SELECT rowid AS rid, id, json FROM products WHERE rowid > ? '
        'ORDER BY rowid LIMIT 500',
        [after],
      );
      if (rows.isEmpty) return;
      final batch = db.batch();
      for (final r in rows) {
        Map<String, dynamic> j = const {};
        try {
          final d = jsonDecode(r['json'] as String);
          if (d is Map) j = Map<String, dynamic>.from(d);
        } on FormatException {
          // keep defaults
        }
        batch.update(
          'products',
          ProductDerived.columnsOf(j),
          where: 'id = ?',
          whereArgs: [r['id']],
        );
      }
      await batch.commit(noResult: true);
      after = rows.last['rid'] as int;
    }
  }

  /// Re-derives every stock row from its product and rebuilds the counters.
  /// Used by the migration and as a repair. Triggers must be absent or the
  /// counters are rebuilt afterwards anyway.
  static Future<void> rebuildStock(DatabaseExecutor db) async {
    await db.execute('''
      UPDATE stock SET
        pname = (SELECT name FROM products WHERE id = stock.product_id),
        psku = (SELECT sku FROM products WHERE id = stock.product_id),
        pbarcode = (SELECT barcode FROM products WHERE id = stock.product_id),
        listed = COALESCE((SELECT 1 FROM products WHERE id = stock.product_id
          AND track_inventory = 1 AND is_active = 1), 0),
        needs = COALESCE((SELECT CASE WHEN stock.quantity <= 0 THEN 2 ELSE 1 END
          FROM products WHERE id = stock.product_id
          AND track_inventory = 1 AND is_active = 1
          AND (stock.quantity <= 0 OR stock.quantity <= min_level)), 0)
    ''');
    await rebuildCounts(db);
  }

  static Future<void> rebuildCounts(DatabaseExecutor db) async {
    await db.execute('DELETE FROM stock_counts');
    await db.execute(
      'INSERT INTO stock_counts(shop_id, listed_n, needs_n, out_n) '
      'SELECT shop_id, SUM(listed), SUM(needs > 0), SUM(needs = 2) '
      'FROM stock GROUP BY shop_id',
    );
  }

  /// Re-derives the product columns of [ids] from their json (stash restore
  /// of rows written before v17).
  static Future<void> refreshProducts(
    DatabaseExecutor db,
    Iterable<String> ids,
  ) async {
    for (final id in ids) {
      final r = await db.query(
        'products',
        columns: ['json'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (r.isEmpty) continue;
      Map<String, dynamic> j = const {};
      try {
        final d = jsonDecode(r.first['json'] as String);
        if (d is Map) j = Map<String, dynamic>.from(d);
      } on FormatException {
        // keep defaults
      }
      await db.update(
        'products',
        ProductDerived.columnsOf(j),
        where: 'id = ?',
        whereArgs: [id],
      );
    }
  }
}
