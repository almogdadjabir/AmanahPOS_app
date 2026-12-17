import 'dart:convert';

import 'package:amana_pos/core/offline/offline_db.dart';
import 'package:amana_pos/core/paging/keyset_window.dart';
import 'package:amana_pos/features/category/data/models/responses/category_response_dto.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:sqflite/sqflite.dart';

enum StockFilter { attention, negative, all, expiring }

/// One line of a stock list. [qty] is the quantity the app shows (synced
/// base plus this phone's waiting changes: `stock.quantity` is rewritten on
/// every stock write, so no outbox query runs here).
class StockRow {
  const StockRow({
    required this.product,
    required this.shopId,
    required this.qty,
    required this.needs,
    this.expiryDate,
    this.batchQty,
    this.at,
  });

  final ProductData product;
  final String shopId;
  final double qty;

  /// 0 fine, 1 low, 2 out.
  final int needs;
  final String? expiryDate;
  final double? batchQty;

  /// When it was last added (recently added list).
  final String? at;

  String get id => product.id ?? '';
  double get min => product.minStockLevel ?? 0;

  /// Below zero: more went out than was ever recorded in. Not the same as
  /// out of stock (exactly zero): the balance itself is wrong or late.
  bool get isNegative => qty < 0;

  /// Exact thousandths of [qty].
  BigInt get units => BigInt.from((qty * 1000).round());
}

class StockCounts {
  const StockCounts({
    this.all = 0,
    this.low = 0,
    this.out = 0,
    this.expiring = 0,
    this.negative = 0,
  });

  final int all;
  final int low;

  /// Zero or below (it includes [negative]).
  final int out;
  final int expiring;

  /// Below zero only.
  final int negative;
  int get attention => low + out;

  /// Exactly zero.
  int get zero => out - negative;

  @override
  bool operator ==(Object other) =>
      other is StockCounts &&
      other.all == all &&
      other.low == low &&
      other.out == out &&
      other.negative == negative &&
      other.expiring == expiring;

  @override
  int get hashCode => Object.hash(all, low, out, expiring, negative);
}

/// Paged, indexed local reads for the Stock screens. Every query is a keyset
/// range over an index, so its cost does not depend on the catalog size.
class StockListStore {
  StockListStore({required OfflineDb db, DateTime Function()? clock})
    : _db = db,
      _clock = clock ?? DateTime.now;

  final OfflineDb _db;
  final DateTime Function() _clock;

  /// Search never reaches deeper than this many hits.
  static const int searchCap = 400;

  static String dayOf(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  String get today => dayOf(_clock());

  /// Upper bound of a prefix range.
  static String _hi(String q) => '$q￿';

  // ---- counts (counters, O(1); expiring = index range over the alerts) ----

  /// With a [categoryId] there is no stored counter: the category's own
  /// products are summed (cost follows the category, not the catalog).
  Future<StockCounts> counts(String shopId, {String? categoryId}) async {
    final db = await _db.database;
    final c = categoryId == null
        ? await db.rawQuery(
            'SELECT listed_n, needs_n, out_n FROM stock_counts '
            'WHERE shop_id = ?',
            [shopId],
          )
        : await db.rawQuery(
            'SELECT SUM(s.listed) AS listed_n, SUM(s.needs > 0) AS needs_n, '
            'SUM(s.needs = 2) AS out_n FROM $_inCategory '
            'WHERE p.category_id = ?',
            [shopId, categoryId],
          );
    // Index range over the attention rows (quantity < 0), never a table scan.
    final (negFrom, negArgs) = _scope(shopId, categoryId);
    final neg = await db.rawQuery(
      'SELECT COUNT(*) AS n FROM $negFrom AND s.needs > 0 AND s.quantity < 0',
      negArgs,
    );
    final e = await db.rawQuery(
      'SELECT COUNT(*) AS n FROM expiry_batches e '
      '${categoryId == null ? '' : 'CROSS JOIN products p ON p.id = e.product_id '}'
      'WHERE e.shop_id = ? '
      'AND e.on_hand > 0 AND e.alert_date <= ? AND e.active = 1'
      '${categoryId == null ? '' : ' AND p.category_id = ?'}',
      [shopId, today, ?categoryId],
    );
    final all = c.isEmpty ? 0 : (c.first['listed_n'] as int? ?? 0);
    final needs = c.isEmpty ? 0 : (c.first['needs_n'] as int? ?? 0);
    final out = c.isEmpty ? 0 : (c.first['out_n'] as int? ?? 0);
    return StockCounts(
      all: all,
      low: needs - out,
      out: out,
      negative: Sqflite.firstIntValue(neg) ?? 0,
      expiring: Sqflite.firstIntValue(e) ?? 0,
    );
  }

  /// The categories the filter offers, by name (soft-deleted ones hidden).
  Future<List<CategoryData>> categories() async {
    final db = await _db.database;
    final rows = await db.query(
      'categories',
      columns: ['json'],
      orderBy: 'name COLLATE NOCASE',
    );
    final out = <CategoryData>[];
    for (final r in rows) {
      try {
        final d = jsonDecode(r['json'] as String);
        if (d is Map && d['is_active'] != false) {
          out.add(CategoryData.fromJson(Map<String, dynamic>.from(d)));
        }
      } on FormatException {
        continue;
      }
    }
    return out;
  }

  // ---- Stock tab lists ----

  static ProductData _product(Object? json) {
    try {
      final d = jsonDecode(json as String);
      if (d is Map) return ProductData.fromJson(Map<String, dynamic>.from(d));
    } on FormatException {
      // fall through
    }
    return const ProductData();
  }

  StockRow _stockRow(Map<String, Object?> r) => StockRow(
    product: _product(r['json']),
    shopId: r['shop_id'] as String? ?? '',
    qty: (r['quantity'] as num?)?.toDouble() ?? 0,
    needs: r['needs'] as int? ?? 0,
    expiryDate: r['expiry_date'] as String?,
    batchQty: (r['batch_qty'] as num?)?.toDouble(),
  );

  /// A category's stock rows, driven from the products so the cost follows
  /// the category's size. Takes the shop id as its one argument.
  static const String _inCategory =
      'products p CROSS JOIN stock s '
      'ON s.product_id = p.id AND s.shop_id = ?';

  /// The FROM and WHERE of a stock list, for all products or one category.
  (String, List<Object?>) _scope(String shopId, String? categoryId) =>
      categoryId == null
      ? (
          'stock s CROSS JOIN products p ON p.id = s.product_id '
              'WHERE s.shop_id = ?',
          [shopId],
        )
      : ('$_inCategory WHERE p.category_id = ?', [shopId, categoryId]);

  /// Needs attention: low and out, emptiest first. Anchor: `[qty, id]`.
  Future<PageResult<StockRow>> attentionPage(
    String shopId,
    Object? after,
    int limit, {
    String? categoryId,
    bool negativeOnly = false,
  }) async {
    final db = await _db.database;
    final a = after as List?;
    final (from, args) = _scope(shopId, categoryId);
    final rows = await db.rawQuery(
      'SELECT s.product_id, s.shop_id, s.quantity, s.needs, p.json '
      'FROM $from AND s.needs > 0 '
      '${negativeOnly ? 'AND s.quantity < 0 ' : ''}'
      '${a == null ? '' : 'AND s.quantity >= ? AND (s.quantity > ? OR s.product_id > ?) '}'
      'ORDER BY s.quantity, s.product_id LIMIT ?',
      [
        ...args,
        if (a != null) ...[a[0], a[0], a[1]],
        limit,
      ],
    );
    return _result(rows, limit, (r) => [r['quantity'], r['product_id']]);
  }

  /// Every listed product by name. Anchor: `[pname, id]`.
  Future<PageResult<StockRow>> allPage(
    String shopId,
    Object? after,
    int limit, {
    String? categoryId,
  }) async {
    final db = await _db.database;
    final a = after as List?;
    final (from, args) = _scope(shopId, categoryId);
    final rows = await db.rawQuery(
      'SELECT s.product_id, s.shop_id, s.quantity, s.needs, s.pname, p.json '
      'FROM $from AND s.listed = 1 '
      '${a == null ? '' : 'AND s.pname >= ? AND (s.pname > ? OR s.product_id > ?) '}'
      'ORDER BY s.pname, s.product_id LIMIT ?',
      [
        ...args,
        if (a != null) ...[a[0], a[0], a[1]],
        limit,
      ],
    );
    return _result(rows, limit, (r) => [r['pname'], r['product_id']]);
  }

  /// Batches inside their alert window, soonest first. Anchor `[date, id]`.
  Future<PageResult<StockRow>> expiringPage(
    String shopId,
    Object? after,
    int limit, {
    String? categoryId,
  }) async {
    final db = await _db.database;
    final a = after as List?;
    final rows = await db.rawQuery(
      'SELECT e.id AS bid, e.shop_id, e.alert_date, e.expiry_date, '
      'e.on_hand AS batch_qty, p.json, '
      'COALESCE(s.quantity, 0) AS quantity, COALESCE(s.needs, 0) AS needs '
      'FROM expiry_batches e CROSS JOIN products p ON p.id = e.product_id '
      'LEFT JOIN stock s ON s.product_id = e.product_id '
      'AND s.shop_id = e.shop_id '
      'WHERE e.shop_id = ? AND e.on_hand > 0 AND e.alert_date <= ? '
      'AND e.active = 1 '
      '${categoryId == null ? '' : 'AND p.category_id = ? '}'
      '${a == null ? '' : 'AND e.alert_date >= ? AND (e.alert_date > ? OR e.id > ?) '}'
      'ORDER BY e.alert_date, e.id LIMIT ?',
      [
        shopId,
        today,
        ?categoryId,
        if (a != null) ...[a[0], a[0], a[1]],
        limit,
      ],
    );
    return _result(rows, limit, (r) => [r['alert_date'], r['bid']]);
  }

  PageResult<StockRow> _result(
    List<Map<String, Object?>> rows,
    int limit,
    Object? Function(Map<String, Object?>) key,
  ) => PageResult(
    [for (final r in rows) _stockRow(r)],
    rows.isEmpty ? null : key(rows.last),
    end: rows.length < limit,
  );

  /// Name / SKU / barcode prefix search over the shop's listed products.
  /// Anchor: how many hits were already returned (search is capped).
  Future<PageResult<StockRow>> searchPage(
    String shopId,
    String query,
    Object? after,
    int limit,
  ) async {
    final skip = (after as int?) ?? 0;
    final want = skip + limit;
    if (want > searchCap) {
      return const PageResult(<StockRow>[], null, end: true);
    }
    final hits = await search(shopId, query, want);
    final rows = hits.length > skip ? hits.sublist(skip) : <StockRow>[];
    final page = rows.length > limit ? rows.sublist(0, limit) : rows;
    return PageResult(
      page,
      skip + page.length,
      end: hits.length < want || want >= searchCap,
    );
  }

  Future<List<StockRow>> search(String shopId, String query, int limit) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final db = await _db.database;
    final seen = <String>{};
    final out = <StockRow>[];
    for (final col in const ['pbarcode', 'psku', 'pname']) {
      if (out.length >= limit) break;
      final rows = await db.rawQuery(
        'SELECT s.product_id, s.shop_id, s.quantity, s.needs, p.json '
        'FROM stock s CROSS JOIN products p ON p.id = s.product_id '
        'WHERE s.shop_id = ? AND s.listed = 1 '
        'AND s.$col >= ? AND s.$col < ? '
        'ORDER BY s.$col, s.product_id LIMIT ?',
        [shopId, q, _hi(q), limit],
      );
      for (final r in rows) {
        if (seen.add(r['product_id'] as String)) out.add(_stockRow(r));
      }
    }
    // Names first reads best; exact barcode / SKU hits stay on top.
    final exact = out.where((r) {
      final p = r.product;
      return (p.barcode ?? '').toLowerCase() == q.toLowerCase() ||
          (p.sku ?? '').toLowerCase() == q.toLowerCase();
    }).toList();
    final rest = out.where((r) => !exact.contains(r)).toList()
      ..sort(
        (a, b) => (a.product.name ?? '').toLowerCase().compareTo(
          (b.product.name ?? '').toLowerCase(),
        ),
      );
    return [...exact, ...rest].take(limit).toList();
  }

  // ---- product-driven reads (Add stock finder, stock count) ----

  static const String _prodSelect =
      'SELECT p.id AS product_id, p.name AS pn, p.json, COALESCE(s.quantity, 0) AS quantity, '
      'COALESCE(s.needs, 2) AS needs FROM products p '
      'LEFT JOIN stock s ON s.product_id = p.id AND s.shop_id = ? ';
  static const String _tracked = 'p.track_inventory = 1 AND p.is_active = 1';

  StockRow _prodRow(Map<String, Object?> r, String shopId) => StockRow(
    product: _product(r['json']),
    shopId: shopId,
    qty: (r['quantity'] as num?)?.toDouble() ?? 0,
    needs: r['needs'] as int? ?? 0,
  );

  /// Tracked products by name, anchor `[name, id]` (stock count list).
  Future<PageResult<StockRow>> productsPage(
    String shopId,
    Object? after,
    int limit,
  ) async {
    final db = await _db.database;
    final a = after as List?;
    final rows = await db.rawQuery(
      '$_prodSelect WHERE $_tracked '
      '${a == null ? '' : 'AND p.name COLLATE NOCASE >= ? AND (p.name COLLATE NOCASE > ? OR p.id > ?) '}'
      'ORDER BY p.name COLLATE NOCASE, p.id LIMIT ?',
      [
        shopId,
        if (a != null) ...[a[0], a[0], a[1]],
        limit,
      ],
    );
    return PageResult(
      [for (final r in rows) _prodRow(r, shopId)],
      rows.isEmpty ? null : [rows.last['pn'], rows.last['product_id']],
      end: rows.length < limit,
    );
  }

  /// Tracked products whose name, SKU or barcode starts with [query].
  Future<List<StockRow>> searchProducts(
    String shopId,
    String query,
    int limit,
  ) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final db = await _db.database;
    final seen = <String>{};
    final out = <StockRow>[];
    for (final col in const ['barcode', 'sku', 'name']) {
      if (out.length >= limit) break;
      final rows = await db.rawQuery(
        '$_prodSelect WHERE $_tracked '
        'AND p.$col COLLATE NOCASE >= ? AND p.$col COLLATE NOCASE < ? '
        'ORDER BY p.$col COLLATE NOCASE, p.id LIMIT ?',
        [shopId, q, _hi(q), limit],
      );
      for (final r in rows) {
        if (seen.add(r['product_id'] as String)) out.add(_prodRow(r, shopId));
      }
    }
    return out.take(limit).toList();
  }

  Future<PageResult<StockRow>> productSearchPage(
    String shopId,
    String query,
    Object? after,
    int limit,
  ) async {
    final skip = (after as int?) ?? 0;
    final want = skip + limit;
    if (want > searchCap) {
      return const PageResult(<StockRow>[], null, end: true);
    }
    final hits = await searchProducts(shopId, query, want);
    final rows = hits.length > skip ? hits.sublist(skip) : <StockRow>[];
    final page = rows.length > limit ? rows.sublist(0, limit) : rows;
    return PageResult(
      page,
      skip + page.length,
      end: hits.length < want || want >= searchCap,
    );
  }

  /// Exact barcode or SKU of a tracked product (a scan).
  Future<StockRow?> byCode(String shopId, String code) async {
    final c = code.trim();
    if (c.isEmpty) return null;
    final db = await _db.database;
    for (final col in const ['barcode', 'sku']) {
      final rows = await db.rawQuery(
        '$_prodSelect WHERE $_tracked AND p.$col COLLATE NOCASE = ? LIMIT 1',
        [shopId, c],
      );
      if (rows.isNotEmpty) return _prodRow(rows.first, shopId);
    }
    return null;
  }

  /// The tracked product [id] with this shop's quantity.
  ///
  /// With [onlyTracked], a product that is inactive or no longer tracks stock
  /// is not returned (it cannot be counted any more).
  Future<StockRow?> productRow(
    String shopId,
    String id, {
    bool onlyTracked = false,
  }) async {
    final db = await _db.database;
    final rows = await db.rawQuery(
      '$_prodSelect WHERE p.id = ? ${onlyTracked ? 'AND $_tracked ' : ''}LIMIT 1',
      [shopId, id],
    );
    return rows.isEmpty ? null : _prodRow(rows.first, shopId);
  }

  /// Products stock was last added to on this shop, newest first. Reads the
  /// newest `stock.add` rows of the outbox (indexed by entity, op, seq).
  Future<List<StockRow>> recentlyAdded(String shopId, {int limit = 15}) async {
    final db = await _db.database;
    final rows = await db.rawQuery(
      "SELECT payload_json, occurred_at FROM outbox WHERE entity = 'stock' "
      "AND op = 'add' ORDER BY seq DESC LIMIT ?",
      [limit * 4],
    );
    final ids = <String, String>{};
    for (final r in rows) {
      try {
        final d = jsonDecode(r['payload_json'] as String);
        if (d is Map &&
            d['shop_id'] == shopId &&
            d['product_id'] is String &&
            ids.length < limit) {
          ids.putIfAbsent(d['product_id'] as String, () {
            return r['occurred_at'] as String? ?? '';
          });
        }
      } on FormatException {
        continue;
      }
    }
    final out = <StockRow>[];
    for (final e in ids.entries) {
      final row = await productRow(shopId, e.key);
      if (row == null || row.product.trackInventory != true) continue;
      out.add(
        StockRow(
          product: row.product,
          shopId: shopId,
          qty: row.qty,
          needs: row.needs,
          at: e.value,
        ),
      );
    }
    return out;
  }
}
