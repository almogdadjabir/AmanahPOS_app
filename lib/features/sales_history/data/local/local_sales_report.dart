import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../../core/offline/offline_db.dart';
import '../../../../core/time/business_day.dart';
import '../../../dashboard/data/local/local_dashboard_queries.dart';
import '../../../debts/data/debt_store.dart';
import '../../../debts/domain/debt.dart';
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

  /// Payment method of a record that never stored one.
  static const String unknownMethod = 'unknown';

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
    // A record with no method is its own "not recorded" row: never cash.
    String keyOf(String m) => m.trim().isEmpty ? unknownMethod : m;
    final receivedCents = <String, int>{};
    final soldCounts = <String, int>{};
    shared.cents.forEach((m, c) {
      receivedCents[keyOf(m)] = (receivedCents[keyOf(m)] ?? 0) + c;
    });
    shared.counts.forEach((m, c) {
      soldCounts[keyOf(m)] = (soldCounts[keyOf(m)] ?? 0) + c;
    });
    final refundedCents = <String, int>{};
    for (final e in back.byMethod.entries) {
      refundedCents[keyOf(e.key)] =
          (refundedCents[keyOf(e.key)] ?? 0) + e.value;
    }
    final methodCents = <String, int>{
      for (final m in {...receivedCents.keys, ...refundedCents.keys})
        m: (receivedCents[m] ?? 0) - (refundedCents[m] ?? 0),
    };
    final products = await _topProducts(db, w, back);
    final returned = await _returnedProducts(db, back);
    final profit = await _profit(db, w, back);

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
          if (e.value != 0 || soldCounts.containsKey(e.key))
            PaymentMethodBreakdown(
              method: e.key,
              amount: _money(e.value),
              count: soldCounts[e.key] ?? 0,
              receivedAmount: _money(receivedCents[e.key] ?? 0),
              refundedAmount: _money(refundedCents[e.key] ?? 0),
            ),
      ],
      topProducts: products,
      returnedProducts: returned,
      profit: profit,
      collections: await _collections(db, start, end, shopId),
      stockWatch: await _stockWatch(db, shopId, tenant),
      unsoldProducts: await _unsold(db, w, shopId),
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
        'SELECT i.id AS id, i.product_id AS pid, p.category_id AS cid, '
        'i.unit_cost AS uc, i.is_custom AS custom '
        'FROM sale_items i LEFT JOIN products p ON p.id = i.product_id '
        'WHERE i.id IN '
        '(${List.filled(chunk.length, '?').join(',')})',
        chunk,
      );
      for (final f in found) {
        final v = lines['${f['id']}']!;
        // A returned line with a known cost takes its revenue and its cost
        // back out of the profit; one without cost was never in it.
        final uc = double.tryParse('${f['uc'] ?? ''}');
        if (uc != null) {
          final cost = (v.qty * uc * 100 / 1000).round();
          out.costedBackCents += v.cents;
          out.costBackCents += cost;
          final ck = '${f['cid'] ?? ''}';
          final o = out.costedBackByCategory[ck] ?? (rev: 0, cost: 0);
          out.costedBackByCategory[ck] = (
            rev: o.rev + v.cents,
            cost: o.cost + cost,
          );
        }
        if (f['custom'] == 1) continue;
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

  /// Counts from the stock index (`stock_counts`, kept by triggers) plus the
  /// tracked products below zero. A snapshot of now. Null when unreadable.
  Future<SalesStockWatch?> _stockWatch(
    Database db,
    String? shopId,
    String? tenant,
  ) async {
    try {
      final visible = SaleLocalStore.visibleShopSql('shop_id', tenant);
      final counts = await db.rawQuery(
        'SELECT COALESCE(SUM(needs_n), 0) AS n, COALESCE(SUM(out_n), 0) AS o '
        'FROM stock_counts WHERE ${visible.sql}'
        '${shopId == null ? '' : ' AND shop_id = ?'}',
        [...visible.args, ?shopId],
      );
      final neg = await db.rawQuery(
        'SELECT COUNT(*) AS c FROM stock WHERE listed = 1 AND quantity < 0 '
        'AND ${visible.sql}${shopId == null ? '' : ' AND shop_id = ?'}',
        [...visible.args, ?shopId],
      );
      return SalesStockWatch(
        needsAttention: _int(counts.first['n']),
        outOfStock: _int(counts.first['o']),
        negative: _int(neg.first['c']),
      );
    } on DatabaseException {
      return null;
    }
  }

  /// Repayments and write-offs dated in the range (a rejected entry counts
  /// for nothing), and what customers owe now.
  Future<SalesCollections?> _collections(
    Database db,
    String start,
    String end,
    String? shopId,
  ) async {
    if ((await db.rawQuery(
      "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = 'debt_entries'",
    )).isEmpty) {
      return null;
    }
    final rows = await db.rawQuery(
      'SELECT kind AS k, amount AS a FROM debt_entries '
      "WHERE occurred_at >= ? AND occurred_at < ? AND sync_state != 'rejected' "
      "${shopId == null ? '' : 'AND (shop_id = ? OR shop_id IS NULL) '}",
      [start, end, ?shopId],
    );
    var paid = 0;
    var paidCount = 0;
    var off = 0;
    for (final r in rows) {
      final cents = _scaled(r['a'], 100);
      if (r['k'] == 'payment') {
        paid += cents;
        paidCount++;
      } else if (r['k'] == 'writeoff') {
        off += cents;
      }
    }
    final List<Debtor> debtors;
    try {
      debtors = await const DebtStore().debtors(db);
    } on FormatException {
      // A balance that cannot be read is hidden, never shown as zero.
      return null;
    }
    final owed = debtors.fold<BigInt>(BigInt.zero, (a, d) => a + d.balance);
    return SalesCollections(
      repayments: _money(paid),
      repaymentCount: paidCount,
      writeOffs: _money(off),
      owedNow: owed.toInt() / 100,
      debtorCount: debtors.length,
    );
  }

  /// Gross profit over the sale lines that stored a cost (`unit_cost`, the
  /// price the shop paid when it sold). Revenue is the line total, so it is
  /// before any sale-level discount and tax; the result is gross profit, not
  /// business profit. Null when no line has a cost.
  Future<SalesProfit?> _profit(
    Database db,
    RevenueWhere w,
    _Returns back,
  ) async {
    final rows = await db.rawQuery('''
      SELECT SUM($_line) AS rev,
        SUM(CASE WHEN i.unit_cost IS NOT NULL AND TRIM(i.unit_cost) != ''
          THEN $_line ELSE 0 END) AS costed,
        SUM(CASE WHEN i.unit_cost IS NOT NULL AND TRIM(i.unit_cost) != ''
          THEN CAST(ROUND(CAST(i.quantity AS REAL) * CAST(i.unit_cost AS REAL)
            * 100) AS INTEGER) ELSE 0 END) AS cost
      FROM sales s JOIN sale_items i ON i.sale_id = s.id
      WHERE ${w.sql}
    ''', w.args);
    if (rows.isEmpty) return null;
    final costed = _int(rows.first['costed']);
    final all = _int(rows.first['rev']);
    if (costed <= 0 || all <= 0) return null;
    return SalesProfit(
      costedSales: _money(costed - back.costedBackCents),
      costOfGoods: _money(_int(rows.first['cost']) - back.costBackCents),
      coverage: costed / all,
    );
  }

  Future<List<SalesTopProduct>> _unsold(
    Database db,
    RevenueWhere w,
    String? shopId,
  ) async {
    final hasStock = (await db.rawQuery(
      "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = 'stock'",
    )).isNotEmpty;
    final stockSql = hasStock
        ? '(SELECT SUM(CAST(st.quantity AS REAL)) FROM stock st '
              'WHERE st.product_id = p.id'
              '${shopId == null ? '' : ' AND st.shop_id = ?'})'
        : 'NULL';
    final rows = await db.rawQuery(
      '''
      SELECT p.id AS pid, p.name AS name, p.thumbnail_url AS thumb,
        p.track_inventory AS track, p.cost_price AS cost, $stockSql AS qty
      FROM products p
      WHERE REPLACE(p.json, ' ', '') NOT LIKE '%"is_active":false%'
        AND p.id NOT IN (
        SELECT i.product_id FROM sales s
          JOIN sale_items i ON i.sale_id = s.id
        WHERE ${w.sql} AND i.product_id IS NOT NULL)
      ORDER BY p.name
    ''',
      [if (hasStock && shopId != null) shopId, ...w.args],
    );
    // One pass over the lines for every product's last sale (there is no
    // product index on them, so a lookup per product would rescan).
    final lastRows = rows.isEmpty
        ? const <Map<String, Object?>>[]
        : await db.rawQuery('''
      SELECT i.product_id AS pid, MAX(s.occurred_at) AS last_at
      FROM sale_items i JOIN sales s ON s.id = i.sale_id
      WHERE s.status IN ('${kRevenueStatuses.join("','")}')
        AND i.product_id IS NOT NULL
      GROUP BY i.product_id
    ''');
    final lastAt = {for (final r in lastRows) '${r['pid']}': r['last_at']};
    final now = DateTime.now().toUtc();
    return [
      for (final r in rows)
        () {
          final tracked = r['track'] == 1;
          final qty = tracked ? (r['qty'] as num?)?.toDouble() ?? 0 : null;
          final cost = (r['cost'] as num?)?.toDouble() ?? 0;
          final last = DateTime.tryParse(
            '${lastAt['${r['pid']}'] ?? ''}',
          )?.toUtc();
          return SalesTopProduct(
            productId: '${r['pid']}',
            name: (r['name'] as String?) ?? '',
            quantitySold: 0,
            grossAmount: 0,
            thumbnailUrl: r['thumb'] as String?,
            stockQuantity: qty,
            daysSinceSold: last == null ? null : now.difference(last).inDays,
            stockCostValue: qty != null && qty > 0 && cost > 0
                ? qty * cost
                : null,
          );
        }(),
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

  /// The products given back most in the range, by quantity (top five).
  Future<List<SalesReturnedProduct>> _returnedProducts(
    Database db,
    _Returns back,
  ) async {
    final ranked = back.byProduct.entries.where((e) => e.value.qty > 0).toList()
      ..sort((a, b) {
        final c = b.value.qty.compareTo(a.value.qty);
        return c != 0 ? c : a.key.compareTo(b.key);
      });
    final top = ranked.take(5).toList();
    if (top.isEmpty) return const [];
    final rows = await db.rawQuery(
      'SELECT id, name FROM products WHERE id IN '
      '(${List.filled(top.length, '?').join(',')})',
      [for (final e in top) e.key],
    );
    final names = {for (final r in rows) '${r['id']}': '${r['name'] ?? ''}'};
    return [
      for (final e in top)
        SalesReturnedProduct(
          productId: e.key,
          name: names[e.key] ?? '',
          quantity: e.value.qty / 1000,
          amount: _money(e.value.cents),
        ),
    ];
  }

  Future<List<SalesTopCategory>> _topCategories(
    Database db,
    RevenueWhere w,
    _Returns back,
  ) async {
    final rows = await db.rawQuery('''
      SELECT c.id AS cid, c.name AS name, SUM($_qty) AS q, SUM($_line) AS a,
        SUM(CASE WHEN i.unit_cost IS NOT NULL AND TRIM(i.unit_cost) != ''
          THEN $_line ELSE 0 END) AS costed,
        SUM(CASE WHEN i.unit_cost IS NOT NULL AND TRIM(i.unit_cost) != ''
          THEN CAST(ROUND(CAST(i.quantity AS REAL) * CAST(i.unit_cost AS REAL)
            * 100) AS INTEGER) ELSE 0 END) AS cost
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
      final costed = _int(r['costed']);
      final gross = _int(r['a']);
      final cb = back.costedBackByCategory[cid] ?? (rev: 0, cost: 0);
      out.add(
        SalesTopCategory(
          categoryId: cid,
          name: (r['name'] as String?) ?? uncategorizedName,
          quantitySold: qty / 1000,
          grossAmount: _money(gross - ret.cents),
          profit: costed <= 0
              ? null
              : _money((costed - cb.rev) - (_int(r['cost']) - cb.cost)),
          profitCoverage: costed <= 0 || gross <= 0 ? null : costed / gross,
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
  // Costed lines taken back, per category: revenue and cost.
  final Map<String, ({int rev, int cost})> costedBackByCategory = {};
  int costedBackCents = 0;
  int costBackCents = 0;
}

class _Tally {
  int cents = 0;
  int count = 0;

  void add(int c) {
    cents += c;
    count++;
  }
}
