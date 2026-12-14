import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../../core/offline/offline_db.dart';
import '../../../../core/time/business_day.dart';
import '../../../dashboard/data/local/local_dashboard_queries.dart';
import '../../../pos/data/local/sale_local_store.dart';
import '../models/sales_report_dto.dart';

/// Sales report straight from the local `sales` tables, so it works offline
/// and agrees with Home and History: the same business-timezone days, the
/// same revenue statuses ([kRevenueStatuses]), the same revenue basis
/// ([saleRevenueCentsSql]) and the same refunds (by refund date).
///
/// [from] and [to] are inclusive calendar days read as business days.
class LocalSalesReport {
  LocalSalesReport({required OfflineDb db, String? Function()? tenantId})
    : _db = db,
      _tenantId = tenantId ?? _noTenant;

  final OfflineDb _db;

  /// Active business (tenant) id; only its shops' sales are visible.
  final String? Function() _tenantId;

  static String? _noTenant() => null;

  static const int _topN = 5;

  /// Bucket for items whose product or category is not stored locally.
  static const String uncategorizedName = 'Uncategorized';

  Future<SalesReport> build({
    required DateTime from,
    required DateTime to,
    String? shopId,
    String? timezone,
    String currency = 'SDG',
    Duration? within,
  }) async {
    final first = BusinessDay.fromDate(from);
    final last = BusinessDay.fromDate(to);
    final start = first.utcTextRange(timezone).start;
    // [within] cuts the range that long after its start ("yesterday by now").
    final fullEnd = last.utcTextRange(timezone).end;
    final cut = within == null
        ? null
        : BusinessDay.utcText(first.startUtc(timezone).add(within));
    final end = cut != null && cut.compareTo(fullEnd) < 0 ? cut : fullEnd;
    final offset = BusinessDay.offsetOf(timezone);
    final db = await _db.database;
    final tenant = _tenantId();
    final w = RevenueWhere(start, end, shopId, tenant);
    final rev = saleRevenueCentsSql();

    final sales = await db.rawQuery('''
      SELECT s.occurred_at AS at, s.payment_method AS method,
        $rev AS gross,
        CAST(ROUND(CAST(s.tax_amount AS REAL) * 100) AS INTEGER) AS tax
      FROM sales s WHERE ${w.sql}
    ''', w.args);
    final refunds = await LocalDashboardQueries.refundsBetween(
      db,
      start,
      end,
      shopId,
      tenant,
    );

    final refundList = await LocalDashboardQueries.refundsListedBetween(
      db,
      start,
      end,
      shopId,
      tenant,
    );

    var gross = 0;
    var tax = 0;
    final byBucket = <String, _Tally>{};
    final refundedByBucket = <String, int>{};
    final byHour = <int, _Tally>{};
    final byWeekday = <int, _Tally>{};
    final singleDay = first == last;
    String bucketOf(DateTime local) =>
        singleDay ? _hourLabel(local.hour) : BusinessDay.fromDate(local).iso;
    for (final r in sales) {
      final cents = _int(r['gross']);
      gross += cents;
      tax += _int(r['tax']);
      final local = DateTime.parse('${r['at']}').toUtc().add(offset);
      final bucket = bucketOf(local);
      byBucket.putIfAbsent(bucket, _Tally.new).add(cents);
      byHour.putIfAbsent(local.hour, _Tally.new).add(cents);
      byWeekday.putIfAbsent(local.weekday, _Tally.new).add(cents);
    }

    for (final r in refundList) {
      final bucket = bucketOf(DateTime.parse(r.at).toUtc().add(offset));
      refundedByBucket[bucket] = (refundedByBucket[bucket] ?? 0) + r.cents;
    }

    final count = sales.length;
    final net = gross - refunds.amount;
    final labels = singleDay
        ? [for (var h = 0; h < 24; h++) _hourLabel(h)]
        : [
            for (
              var d = first;
              d.iso.compareTo(last.iso) <= 0;
              d = d.addDays(1)
            )
              d.iso,
          ];

    // Returns come off the method, product and category they came from, so
    // every block adds up to the net.
    final back = await _returns(db, start, end, shopId, tenant);
    // A split sale is shared over its parts: "split" is not a way of paying.
    final shared = await LocalDashboardQueries.salesByMethod(db, w);
    final methodCents = {...shared.cents};
    for (final e in back.byMethod.entries) {
      methodCents[e.key] = (methodCents[e.key] ?? 0) - e.value;
    }
    final products = await _topProducts(db, w, back);

    return SalesReport(
      rangeFrom: first.iso,
      rangeTo: last.iso,
      currency: currency,
      summary: SalesReportSummary(
        grossSalesAmount: _money(gross),
        netSalesAmount: _money(net),
        salesCount: count,
        averageSaleAmount: count == 0 ? 0 : _money((gross / count).round()),
        refundAmount: _money(refunds.amount),
        refundCount: refunds.count,
        totalTaxCollected: _money(tax),
      ),
      trend: SalesTrend(
        interval: singleDay ? 'hour' : 'day',
        points: [
          for (final label in labels)
            SalesTrendPoint(
              label: label,
              grossAmount: _money(byBucket[label]?.cents ?? 0),
              netAmount: _money(
                (byBucket[label]?.cents ?? 0) - (refundedByBucket[label] ?? 0),
              ),
              salesCount: byBucket[label]?.count ?? 0,
            ),
        ],
      ),
      paymentMethods: [
        for (final e
            in methodCents.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value)))
          if (e.value != 0 || shared.counts.containsKey(e.key))
            PaymentMethodBreakdown(
              method: e.key,
              amount: _money(e.value),
              count: shared.counts[e.key] ?? 0,
            ),
      ],
      topProducts: products,
      unsoldProducts: await _unsold(db, w),
      topCategories: await _topCategories(db, w, back),
      peakHours: [
        for (var h = 0; h < 24; h++)
          PeakHourStat(
            hour: h,
            salesCount: byHour[h]?.count ?? 0,
            amount: _money(byHour[h]?.cents ?? 0),
          ),
      ],
      dayOfWeek: [
        for (var d = 1; d <= 7; d++)
          DayOfWeekStat(
            weekday: d,
            salesCount: byWeekday[d]?.count ?? 0,
            amount: _money(byWeekday[d]?.cents ?? 0),
          ),
      ],
    );
  }

  /// What the range's refunds took back, per payment method, product and
  /// category (cents; quantities in thousandths).
  Future<_Returns> _returns(
    Database db,
    String start,
    String end,
    String? shopId,
    String? tenant,
  ) async {
    final out = _Returns();
    if ((await db.rawQuery(
      "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ?",
      [LocalDashboardQueries.refundsTable],
    )).isEmpty) {
      return out;
    }
    final visible = SaleLocalStore.visibleShopSql('r.shop_id', tenant);
    final rows = await db.rawQuery(
      'SELECT r.sale_id AS sid, COALESCE(r.method, s.payment_method) AS method, r.total AS total, '
      'r.json AS json FROM ${LocalDashboardQueries.refundsTable} r '
      'LEFT JOIN sales s ON s.id = r.sale_id '
      'WHERE r.occurred_at >= ? AND r.occurred_at < ? '
      "AND r.sync_state != 'rejected' "
      "${shopId == null ? '' : 'AND r.shop_id = ? '}AND ${visible.sql}",
      [start, end, ?shopId, ...visible.args],
    );
    out.byMethod.addAll(
      await LocalDashboardQueries.refundCentsByMethod(db, [
        for (final r in rows)
          (
            saleId: '${r['sid']}',
            method: '${r['method'] ?? ''}',
            cents: _scaled(r['total'], 100),
          ),
      ]),
    );
    final lines = <String, ({int qty, int cents})>{};
    for (final r in rows) {
      Object? j;
      try {
        j = jsonDecode('${r['json']}');
      } on FormatException {
        continue;
      }
      final items = j is Map ? j['items'] : null;
      if (items is! List) continue;
      for (final it in items.whereType<Map>()) {
        final line = '${it['sale_item'] ?? it['sale_item_id'] ?? ''}';
        final old = lines[line] ?? (qty: 0, cents: 0);
        lines[line] = (
          qty: old.qty + _scaled(it['quantity'], 1000),
          cents: old.cents + _scaled(it['amount'], 100),
        );
      }
    }
    if (lines.isEmpty) return out;
    final ids = lines.keys.toList();
    for (var i = 0; i < ids.length; i += 500) {
      final chunk = ids.sublist(i, i + 500 > ids.length ? ids.length : i + 500);
      final found = await db.rawQuery(
        'SELECT i.id AS id, i.product_id AS pid, p.category_id AS cid '
        'FROM sale_items i LEFT JOIN products p ON p.id = i.product_id '
        'WHERE i.is_custom = 0 AND i.id IN '
        '(${List.filled(chunk.length, '?').join(',')})',
        chunk,
      );
      for (final f in found) {
        final v = lines['${f['id']}']!;
        final pid = f['pid'];
        if (pid != null) {
          final old = out.byProduct['$pid'] ?? (qty: 0, cents: 0);
          out.byProduct['$pid'] = (
            qty: old.qty + v.qty,
            cents: old.cents + v.cents,
          );
        }
        final cid = '${f['cid'] ?? ''}';
        final old = out.byCategory[cid] ?? (qty: 0, cents: 0);
        out.byCategory[cid] = (
          qty: old.qty + v.qty,
          cents: old.cents + v.cents,
        );
      }
    }
    return out;
  }

  Future<List<SalesTopProduct>> _unsold(Database db, RevenueWhere w) async {
    final rows = await db.rawQuery('''
      SELECT p.id AS pid, p.name AS name, p.thumbnail_url AS thumb
      FROM products p
      WHERE REPLACE(p.json, ' ', '') NOT LIKE '%"is_active":false%'
        AND p.id NOT IN (
        SELECT i.product_id FROM sales s
          JOIN sale_items i ON i.sale_id = s.id
        WHERE ${w.sql} AND i.product_id IS NOT NULL)
      ORDER BY p.name
    ''', w.args);
    return [
      for (final r in rows)
        SalesTopProduct(
          productId: '${r['pid']}',
          name: (r['name'] as String?) ?? '',
          quantitySold: 0,
          grossAmount: 0,
          thumbnailUrl: r['thumb'] as String?,
        ),
    ];
  }

  Future<List<SalesTopProduct>> _topProducts(
    Database db,
    RevenueWhere w,
    _Returns back,
  ) async {
    final rows = await db.rawQuery('''
      SELECT i.product_id AS pid, MAX(i.product_name) AS line_name,
        p.name AS name, p.thumbnail_url AS thumb,
        SUM($_qty) AS q, SUM($_line) AS a
      FROM sales s
        JOIN sale_items i ON i.sale_id = s.id
        LEFT JOIN products p ON p.id = i.product_id
      WHERE ${w.sql} AND i.is_custom = 0 AND i.product_id IS NOT NULL
      GROUP BY i.product_id
      ORDER BY a DESC, pid
    ''', w.args);
    final out = <SalesTopProduct>[];
    for (final r in rows) {
      final ret = back.byProduct['${r['pid']}'] ?? (qty: 0, cents: 0);
      final qty = _int(r['q']) - ret.qty;
      if (qty <= 0) continue;
      out.add(
        SalesTopProduct(
          productId: '${r['pid']}',
          name: (r['name'] as String?)?.trim().isNotEmpty == true
              ? r['name'] as String
              : (r['line_name'] as String? ?? ''),
          quantitySold: qty / 1000,
          grossAmount: _money(_int(r['a']) - ret.cents),
          thumbnailUrl: r['thumb'] as String?,
        ),
      );
    }
    return out..sort((a, b) => b.grossAmount.compareTo(a.grossAmount));
  }

  Future<List<SalesTopCategory>> _topCategories(
    Database db,
    RevenueWhere w,
    _Returns back,
  ) async {
    final rows = await db.rawQuery('''
      SELECT c.id AS cid, c.name AS name, SUM($_qty) AS q, SUM($_line) AS a
      FROM sales s
        JOIN sale_items i ON i.sale_id = s.id
        LEFT JOIN products p ON p.id = i.product_id
        LEFT JOIN categories c ON c.id = p.category_id
      WHERE ${w.sql} AND i.is_custom = 0
      GROUP BY c.id
      ORDER BY a DESC, c.id IS NULL, cid
    ''', w.args);
    final out = <SalesTopCategory>[];
    for (final r in rows) {
      final cid = '${r['cid'] ?? ''}';
      final ret = back.byCategory[cid] ?? (qty: 0, cents: 0);
      final qty = _int(r['q']) - ret.qty;
      if (qty <= 0) continue;
      out.add(
        SalesTopCategory(
          categoryId: cid,
          name: (r['name'] as String?) ?? uncategorizedName,
          quantitySold: qty / 1000,
          grossAmount: _money(_int(r['a']) - ret.cents),
        ),
      );
    }
    out.sort((a, b) => b.grossAmount.compareTo(a.grossAmount));
    return out.take(_topN).toList();
  }

  static const String _qty =
      'CAST(ROUND(CAST(i.quantity AS REAL) * 1000) AS INTEGER)';
  static const String _line =
      'CAST(ROUND(CAST(i.line_total AS REAL) * 100) AS INTEGER)';

  static String _hourLabel(int h) => '${h.toString().padLeft(2, '0')}:00';
  static double _money(int cents) => cents / 100;
  static int _int(Object? v) => v is int ? v : (v is num ? v.toInt() : 0);

  /// A stored decimal text as an integer of 1/[scale].
  static int _scaled(Object? v, int scale) =>
      ((double.tryParse('$v') ?? 0) * scale).round();
}

class _Returns {
  final Map<String, int> byMethod = {};
  final Map<String, ({int qty, int cents})> byProduct = {};
  final Map<String, ({int qty, int cents})> byCategory = {};
}

class _Tally {
  int cents = 0;
  int count = 0;

  void add(int c) {
    cents += c;
    count++;
  }
}
