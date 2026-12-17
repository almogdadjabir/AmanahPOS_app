import 'dart:convert';

import 'package:amana_pos/core/offline/offline_db.dart';
import 'package:amana_pos/core/paging/keyset_window.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';

/// How far the chart looks ahead.
enum ExpiryRange {
  twoWeeks(14, 1, 6),
  month(30, 1, 6),
  quarter(90, 7, 3);

  const ExpiryRange(this.days, this.bucketDays, this.pastBuckets);

  /// Days after today the chart covers.
  final int days;

  /// Days one bar stands for (a week for the 90 day view).
  final int bucketDays;

  /// Bars before today. The first one also holds everything older.
  final int pastBuckets;

  int get futureBuckets => (days / bucketDays).ceil();
  int get bucketCount => pastBuckets + futureBuckets;

  /// Bar index of the bucket that starts today.
  int get todayBucket => pastBuckets;
}

/// One bar: the batches whose expiry date falls in it.
class ExpiryBucket {
  const ExpiryBucket({this.batches = 0, this.units = 0, this.cost = 0});

  final int batches;
  final double units;
  final double cost;
}

class ExpiryChartData {
  const ExpiryChartData({required this.range, required this.buckets});

  final ExpiryRange range;

  /// Dense: exactly [ExpiryRange.bucketCount] entries.
  final List<ExpiryBucket> buckets;

  int get batches => buckets.fold(0, (a, b) => a + b.batches);
  double get units => buckets.fold(0.0, (a, b) => a + b.units);
  double get cost => buckets.fold(0.0, (a, b) => a + b.cost);
}

/// Exact totals over every batch (not over loaded pages).
class ExpiryHeadline {
  const ExpiryHeadline({
    this.expiredBatches = 0,
    this.expiredUnits = 0,
    this.expiredCost = 0,
    this.weekBatches = 0,
    this.weekUnits = 0,
    this.weekCost = 0,
  });

  final int expiredBatches;
  final double expiredUnits;
  final double expiredCost;
  final int weekBatches;
  final double weekUnits;
  final double weekCost;
}

class ExpiryCategoryRow {
  const ExpiryCategoryRow({
    required this.id,
    required this.name,
    required this.batches,
    required this.units,
    required this.cost,
  });

  final String? id;
  final String? name;
  final int batches;
  final double units;
  final double cost;
}

/// One batch line.
class ExpiryBatchRow {
  const ExpiryBatchRow({
    required this.id,
    required this.product,
    required this.shopId,
    required this.expiryDate,
    required this.qty,
    required this.unitCost,
  });

  final String id;
  final ProductData product;
  final String shopId;

  /// `yyyy-MM-dd`.
  final String expiryDate;
  final double qty;
  final double unitCost;

  double get cost => qty * unitCost;
}

class ForecastRow {
  const ForecastRow({
    required this.batch,
    required this.daysLeft,
    required this.perDay,
    required this.willSell,
  });

  final ExpiryBatchRow batch;
  final int daysLeft;

  /// Units sold per day over the last 30 days.
  final double perDay;
  final double willSell;

  double get qty => batch.qty;
  double get willExpire => (qty - willSell) < 0 ? 0 : qty - willSell;
  bool get noSales => perDay <= 0;
}

enum BatchFilter { all, expired, week, month }

class BatchCounts {
  const BatchCounts({
    this.all = 0,
    this.expired = 0,
    this.week = 0,
    this.month = 0,
    this.allUnits = 0,
    this.expiredUnits = 0,
    this.weekUnits = 0,
    this.monthUnits = 0,
  });

  final int all;
  final int expired;
  final int week;
  final int month;

  /// The same windows in units.
  final double allUnits;
  final double expiredUnits;
  final double weekUnits;
  final double monthUnits;

  int of(BatchFilter f) => switch (f) {
    BatchFilter.all => all,
    BatchFilter.expired => expired,
    BatchFilter.week => week,
    BatchFilter.month => month,
  };

  @override
  bool operator ==(Object other) =>
      other is BatchCounts &&
      other.all == all &&
      other.expired == expired &&
      other.week == week &&
      other.month == month &&
      other.allUnits == allUnits &&
      other.expiredUnits == expiredUnits &&
      other.weekUnits == weekUnits &&
      other.monthUnits == monthUnits;

  @override
  int get hashCode => Object.hash(
    all,
    expired,
    week,
    month,
    allUnits,
    expiredUnits,
    weekUnits,
    monthUnits,
  );
}

/// Indexed local reads for the expiry report.
///
/// Every number comes from SQL over `expiry_batches` (index
/// `(shop_id, expiry_date, id)`), never from loaded rows:
/// - the chart is one `GROUP BY` of the bar index (a few dozen rows back),
/// - the categories are one grouped query,
/// - the forecast reads the ~20 soonest batches only,
/// - the batch list is a keyset window (no OFFSET, bounded memory).
/// An aggregate still reads the batches inside its date window (an index
/// range), so it grows with those, never with the rest of the table.
class ExpiryReportStore {
  /// [clock] answers "which business day is it": only its y/m/d fields are
  /// read (pass the business wall time, never the device's local day).
  /// [instant] is the real current instant, for rolling time windows (the
  /// sales rate); it defaults to [clock].
  ExpiryReportStore({
    required OfflineDb db,
    DateTime Function()? clock,
    DateTime Function()? instant,
  }) : _db = db,
       _clock = clock ?? DateTime.now,
       _instant = instant ?? clock ?? DateTime.now;

  final OfflineDb _db;
  final DateTime Function() _clock;
  final DateTime Function() _instant;

  /// Search never reaches deeper than this many hits.
  static const int searchCap = 400;

  /// Products a search may match before their batches are read.
  static const int _searchProducts = 60;

  /// How many soonest-expiring batches the forecast looks at.
  static const int forecastLimit = 20;

  static String _dayOf(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  DateTime get _todayDate {
    final n = _clock();
    return DateTime(n.year, n.month, n.day);
  }

  String get today => _dayOf(_todayDate);

  /// `yyyy-MM-dd` of today plus [days].
  String plus(int days) {
    final t = _todayDate;
    return _dayOf(DateTime(t.year, t.month, t.day + days));
  }

  /// Aggregates read the covering index `idx_expiry_date` only: cost,
  /// category and active are kept on the batch by triggers.
  static const String _agg = 'FROM expiry_batches e ';
  static const String _cost = 'e.on_hand * e.unit_cost';
  static const String _byProduct =
      'FROM expiry_batches e INDEXED BY idx_expiry_product ';

  /// Batch lines also read the product (name, thumbnail) by primary key.
  static const String _from =
      'FROM expiry_batches e CROSS JOIN products p ON p.id = e.product_id ';
  static const String _where =
      'WHERE e.shop_id = ? AND e.on_hand > 0 AND e.active = 1 ';

  static double _d(Object? v) => (v as num?)?.toDouble() ?? 0;

  // ---- chart ----

  /// One aggregate query: the bar index of every batch is computed in SQL and
  /// grouped, so the answer has at most [ExpiryRange.bucketCount] rows.
  Future<ExpiryChartData> chart(String shopId, ExpiryRange range) async {
    final db = await _db.database;
    final past = range.pastBuckets * range.bucketDays;
    final rows = await db.rawQuery(
      'SELECT (MAX(CAST(ROUND(julianday(e.expiry_date) - julianday(?)) '
      'AS INTEGER), ?) + ?) / ? AS b, COUNT(*) AS n, '
      'SUM(e.on_hand) AS u, SUM($_cost) AS c '
      '$_agg$_where AND e.expiry_date < ? GROUP BY b',
      [today, -past, past, range.bucketDays, shopId, plus(range.days)],
    );
    final out = List<ExpiryBucket>.filled(
      range.bucketCount,
      const ExpiryBucket(),
    );
    for (final r in rows) {
      final b = (r['b'] as num?)?.toInt() ?? -1;
      if (b < 0 || b >= out.length) continue;
      out[b] = ExpiryBucket(
        batches: (r['n'] as num?)?.toInt() ?? 0,
        units: _d(r['u']),
        cost: _d(r['c']),
      );
    }
    return ExpiryChartData(range: range, buckets: out);
  }

  /// Date window `[lo, hi)` of bar [i] (`lo` null: everything older).
  ({String? lo, String hi}) bucketWindow(ExpiryRange range, int i) {
    final bd = range.bucketDays;
    final lo = i == 0 ? null : plus((i - range.pastBuckets) * bd);
    final end = ((i - range.pastBuckets + 1) * bd).clamp(-100000, range.days);
    return (lo: lo, hi: plus(end));
  }

  /// The soonest batches of one bar (the scrub list).
  Future<List<ExpiryBatchRow>> bucketBatches(
    String shopId,
    ExpiryRange range,
    int bucket, {
    int limit = 8,
  }) async {
    final db = await _db.database;
    final w = bucketWindow(range, bucket);
    final rows = await db.rawQuery(
      '$_batchSelect$_from$_where'
      '${w.lo == null ? '' : 'AND e.expiry_date >= ? '}'
      'AND e.expiry_date < ? ORDER BY e.expiry_date, e.id LIMIT ?',
      [shopId, if (w.lo != null) w.lo, w.hi, limit],
    );
    return [for (final r in rows) _batch(r)];
  }

  // ---- totals ----

  Future<ExpiryHeadline> headline(String shopId) async {
    final db = await _db.database;
    final t = today;
    final rows = await db.rawQuery(
      'SELECT '
      'SUM(e.expiry_date < ?) AS xn, '
      'SUM(CASE WHEN e.expiry_date < ? THEN e.on_hand ELSE 0 END) AS xu, '
      'SUM(CASE WHEN e.expiry_date < ? THEN $_cost '
      'ELSE 0 END) AS xc, '
      'SUM(e.expiry_date >= ?) AS wn, '
      'SUM(CASE WHEN e.expiry_date >= ? THEN e.on_hand ELSE 0 END) AS wu, '
      'SUM(CASE WHEN e.expiry_date >= ? THEN $_cost '
      'ELSE 0 END) AS wc '
      '$_agg$_where AND e.expiry_date < ?',
      [t, t, t, t, t, t, shopId, plus(7)],
    );
    if (rows.isEmpty) return const ExpiryHeadline();
    final r = rows.first;
    return ExpiryHeadline(
      expiredBatches: (r['xn'] as num?)?.toInt() ?? 0,
      expiredUnits: _d(r['xu']),
      expiredCost: _d(r['xc']),
      weekBatches: (r['wn'] as num?)?.toInt() ?? 0,
      weekUnits: _d(r['wu']),
      weekCost: _d(r['wc']),
    );
  }

  /// Exact chip counts over every batch of the "All" window.
  Future<BatchCounts> counts(String shopId, {String? productId}) async {
    final db = await _db.database;
    final t = today;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS n, SUM(e.expiry_date < ?) AS x, '
      'SUM(e.expiry_date >= ? AND e.expiry_date < ?) AS w, '
      'SUM(e.expiry_date >= ? AND e.expiry_date < ?) AS m, '
      'SUM(e.on_hand) AS nu, '
      'SUM(CASE WHEN e.expiry_date < ? THEN e.on_hand ELSE 0 END) AS xu, '
      'SUM(CASE WHEN e.expiry_date >= ? AND e.expiry_date < ? '
      'THEN e.on_hand ELSE 0 END) AS wu, '
      'SUM(CASE WHEN e.expiry_date >= ? AND e.expiry_date < ? '
      'THEN e.on_hand ELSE 0 END) AS mu '
      '${productId == null ? _agg : _byProduct}$_where '
      '${productId == null ? '' : 'AND e.product_id = ? '}',
      [
        t, t, plus(7), t, plus(30), // counts
        t, t, plus(7), t, plus(30), // units
        shopId, ?productId,
      ],
    );
    if (rows.isEmpty) return const BatchCounts();
    final r = rows.first;
    return BatchCounts(
      all: (r['n'] as num?)?.toInt() ?? 0,
      expired: (r['x'] as num?)?.toInt() ?? 0,
      week: (r['w'] as num?)?.toInt() ?? 0,
      month: (r['m'] as num?)?.toInt() ?? 0,
      allUnits: _d(r['nu']),
      expiredUnits: _d(r['xu']),
      weekUnits: _d(r['wu']),
      monthUnits: _d(r['mu']),
    );
  }

  // ---- categories ----

  /// The [limit] categories holding the most cost (or units) that expire
  /// from today (inclusive) to the end of the chart window (exclusive).
  /// Already-expired batches are NOT here: they are the headline's
  /// "expired" figure, so the breakdown adds up to [ExpiryReportCubit.ahead].
  Future<List<ExpiryCategoryRow>> categories(
    String shopId,
    ExpiryRange range, {
    required bool byCost,
    int limit = 5,
  }) async {
    final db = await _db.database;
    final order = byCost ? 'c' : 'u';
    final rows = await db.rawQuery(
      'SELECT t.cid, t.n, t.u, t.c, k.name AS cname FROM ('
      'SELECT e.category_id AS cid, COUNT(*) AS n, SUM(e.on_hand) AS u, '
      'SUM($_cost) AS c '
      '$_agg$_where AND e.expiry_date >= ? AND e.expiry_date < ? '
      'GROUP BY e.category_id ORDER BY $order DESC LIMIT ?) t '
      'LEFT JOIN categories k ON k.id = t.cid ORDER BY t.$order DESC',
      [shopId, today, plus(range.days), limit],
    );
    return [
      for (final r in rows)
        ExpiryCategoryRow(
          id: r['cid'] as String?,
          name: r['cname'] as String?,
          batches: (r['n'] as num?)?.toInt() ?? 0,
          units: _d(r['u']),
          cost: _d(r['c']),
        ),
    ];
  }

  // ---- forecast ----

  /// Will the soonest batches sell in time? Units per day come from the last
  /// 30 days of this shop's sales, read only for the products of the
  /// [forecastLimit] soonest batches. Older batches of a product sell first
  /// (FIFO), so a later batch only gets the capacity the earlier left.
  Future<List<ForecastRow>> forecast(String shopId, ExpiryRange range) async {
    final db = await _db.database;
    final rows = await db.rawQuery(
      '$_batchSelect$_from$_where AND e.expiry_date >= ? '
      'AND e.expiry_date < ? ORDER BY e.expiry_date, e.id LIMIT ?',
      [shopId, today, plus(range.days), forecastLimit],
    );
    if (rows.isEmpty) return const [];
    final batches = [for (final r in rows) _batch(r)];
    final ids = {for (final b in batches) b.product.id ?? ''}..remove('');
    final rate = await _salesPerDay(shopId, ids);
    final consumed = <String, double>{};
    final out = <ForecastRow>[];
    final t = _todayDate;
    for (final b in batches) {
      final id = b.product.id ?? '';
      final exp = DateTime.tryParse(b.expiryDate);
      final days = exp == null
          ? 0
          : DateTime(exp.year, exp.month, exp.day).difference(t).inDays;
      final perDay = rate[id] ?? 0;
      final before = consumed[id] ?? 0;
      final cap = perDay * days - before;
      var sell = cap <= 0 ? 0.0 : (cap < b.qty ? cap : b.qty);
      sell = (sell * 100).floorToDouble() / 100;
      consumed[id] = before + sell;
      out.add(
        ForecastRow(batch: b, daysLeft: days, perDay: perDay, willSell: sell),
      );
    }
    return out;
  }

  Future<Map<String, double>> _salesPerDay(
    String shopId,
    Set<String> ids,
  ) async {
    if (ids.isEmpty) return const {};
    try {
      final db = await _db.database;
      final since = _instant()
          .subtract(const Duration(days: 30))
          .toUtc()
          .toIso8601String();
      final marks = List.filled(ids.length, '?').join(',');
      final rows = await db.rawQuery(
        'SELECT i.product_id AS pid, SUM(CAST(i.quantity AS REAL)) AS sold '
        'FROM sales s CROSS JOIN sale_items i ON i.sale_id = s.id '
        "WHERE s.shop_id = ? AND s.occurred_at >= ? AND s.status != 'cancelled' "
        "AND s.sync_state != 'rejected' AND i.product_id IN ($marks) "
        'GROUP BY i.product_id',
        [shopId, since, ...ids],
      );
      return {
        for (final r in rows)
          if (r['pid'] is String) r['pid'] as String: _d(r['sold']) / 30,
      };
    } catch (_) {
      return const {};
    }
  }

  /// What is left of one product's batches on this shop's shelf, whatever
  /// their date, oldest first.
  Future<List<ExpiryBatchRow>> productShelf(
    String shopId,
    String productId,
  ) async {
    final db = await _db.database;
    final rows = await db.rawQuery(
      '$_batchSelect${_byProduct}CROSS JOIN products p ON p.id = e.product_id '
      '$_where AND e.product_id = ? ORDER BY e.expiry_date, e.id',
      [shopId, productId],
    );
    return [for (final r in rows) _batch(r)];
  }

  /// What is left of one batch right now (0 when it is gone), read fresh:
  /// a removal re-checks it so a stale row can never take stock twice.
  Future<double> batchOnHand(String batchId) async {
    final db = await _db.database;
    final rows = await db.rawQuery(
      'SELECT e.on_hand AS q FROM expiry_batches e '
      'WHERE e.id = ? AND e.active = 1',
      [batchId],
    );
    return rows.isEmpty ? 0 : _d(rows.first['q']);
  }

  // ---- all batches (keyset paged) ----

  static const String _batchSelect =
      'SELECT e.id AS bid, e.shop_id, e.expiry_date, e.on_hand AS bq, '
      'p.json, e.unit_cost AS cost ';

  ExpiryBatchRow _batch(Map<String, Object?> r) {
    ProductData product = const ProductData();
    try {
      final d = jsonDecode(r['json'] as String);
      if (d is Map) {
        product = ProductData.fromJson(Map<String, dynamic>.from(d));
      }
    } on FormatException {
      // keep the empty product
    }
    return ExpiryBatchRow(
      id: r['bid'] as String? ?? '',
      product: product,
      shopId: r['shop_id'] as String? ?? '',
      expiryDate: r['expiry_date'] as String? ?? '',
      qty: _d(r['bq']),
      unitCost: _d(r['cost']),
    );
  }

  ({String? lo, String? hi}) _filterWindow(BatchFilter f) => switch (f) {
    // Everything on the shelf, however far its date.
    BatchFilter.all => (lo: null, hi: null),
    BatchFilter.expired => (lo: null, hi: today),
    BatchFilter.week => (lo: today, hi: plus(7)),
    BatchFilter.month => (lo: today, hi: plus(30)),
  };

  /// Soonest first. Anchor `[expiry_date, id]`.
  Future<PageResult<ExpiryBatchRow>> batchesPage(
    String shopId,
    BatchFilter filter,
    Object? after,
    int limit, {
    String? productId,
  }) async {
    final db = await _db.database;
    final w = _filterWindow(filter);
    final a = after as List?;
    final rows = await db.rawQuery(
      '$_batchSelect'
      '${productId == null ? _from : '${_byProduct}CROSS JOIN products p ON p.id = e.product_id '}'
      '$_where'
      '${productId == null ? '' : 'AND e.product_id = ? '}'
      '${w.lo == null ? '' : 'AND e.expiry_date >= ? '}'
      '${w.hi == null ? '' : 'AND e.expiry_date < ? '}'
      '${a == null ? '' : 'AND e.expiry_date >= ? AND (e.expiry_date > ? OR e.id > ?) '}'
      'ORDER BY e.expiry_date, e.id LIMIT ?',
      [
        shopId,
        ?productId,
        ?w.lo,
        ?w.hi,
        if (a != null) ...[a[0], a[0], a[1]],
        limit,
      ],
    );
    return PageResult(
      [for (final r in rows) _batch(r)],
      rows.isEmpty ? null : [rows.last['expiry_date'], rows.last['bid']],
      end: rows.length < limit,
    );
  }

  static String _hi(String q) => '$q￿';

  /// Products of the shop whose name, SKU or barcode starts with [q].
  Future<List<String>> _matchingProducts(String q) async {
    final db = await _db.database;
    final ids = <String>{};
    for (final col in const ['barcode', 'sku', 'name']) {
      if (ids.length >= _searchProducts) break;
      final rows = await db.rawQuery(
        'SELECT p.id FROM products p WHERE p.track_inventory = 1 '
        'AND p.is_active = 1 AND p.$col COLLATE NOCASE >= ? '
        'AND p.$col COLLATE NOCASE < ? '
        'ORDER BY p.$col COLLATE NOCASE, p.id LIMIT ?',
        [q, _hi(q), _searchProducts],
      );
      for (final r in rows) {
        ids.add(r['id'] as String);
      }
    }
    return ids.take(_searchProducts).toList();
  }

  /// Search inside the filter. The hits are capped, so the anchor is the
  /// number of rows already returned.
  Future<PageResult<ExpiryBatchRow>> searchPage(
    String shopId,
    BatchFilter filter,
    String query,
    Object? after,
    int limit,
  ) async {
    final skip = (after as int?) ?? 0;
    final want = skip + limit;
    final q = query.trim();
    if (q.isEmpty || want > searchCap + limit) {
      return const PageResult(<ExpiryBatchRow>[], null, end: true);
    }
    final ids = await _matchingProducts(q);
    if (ids.isEmpty) {
      return const PageResult(<ExpiryBatchRow>[], null, end: true);
    }
    final db = await _db.database;
    final w = _filterWindow(filter);
    final marks = List.filled(ids.length, '?').join(',');
    final cap = want > searchCap ? searchCap : want;
    final rows = await db.rawQuery(
      '$_batchSelect'
      'FROM expiry_batches e INDEXED BY idx_expiry_product '
      'CROSS JOIN products p ON p.id = e.product_id '
      '$_where AND e.product_id IN ($marks) '
      '${w.lo == null ? '' : 'AND e.expiry_date >= ? '}'
      '${w.hi == null ? '' : 'AND e.expiry_date < ? '}'
      'ORDER BY e.expiry_date, e.id LIMIT ?',
      [shopId, ...ids, ?w.lo, ?w.hi, cap],
    );
    final all = [for (final r in rows) _batch(r)];
    final page = all.length > skip
        ? all.sublist(skip, all.length < want ? all.length : want)
        : <ExpiryBatchRow>[];
    return PageResult(
      page,
      skip + page.length,
      end: all.length < want || want >= searchCap,
    );
  }
}
