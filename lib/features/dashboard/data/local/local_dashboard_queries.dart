import 'dart:async';
import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../../core/offline/offline_db.dart';
import '../../../../core/sync/db_change_notifier.dart';
import '../../../../core/time/business_clock.dart';
import '../../../../core/time/business_day.dart';
import '../../../pos/data/local/sale_local_store.dart';
import '../../../pos/domain/sale_math.dart';
import '../../domain/entities/dashboard_summary.dart';

/// Revenue basis of every dashboard amount (gross, cash, Bankak, payment
/// breakdown, average, sparkline, shift, comparison), as SQL integer cents
/// for the `sales` row aliased [alias].
///
/// The app matches the LIVE BE endpoint `GET sales/dashboard-summary/`
/// (`amanaPOS-be/apps/sales/views.py` `DashboardSummaryView`), which sums
/// `Sale.total_amount` (= local `sales.subtotal`: Σ line totals BEFORE the
/// sale discount and exclusive tax) and groups the payment breakdown by
/// `sale.payment_method` (a split sale is one `split` entry).
/// `amanaPOS-be/docs/sync-contract.md` "Reporting definitions" says
/// `net_amount` and `sale.payments[]` instead; that discrepancy is listed in
/// `docs/BE_GAPS.md`. Switching to the contract is this one line (use
/// `net_amount`) plus [_breakdown] (read `sale_payments`).
String saleRevenueCentsSql([String alias = 's']) => _cents('$alias.subtotal');

/// `REVENUE_STATUSES` (apps/sales/models/sale.py): `pending` and
/// `cancelled` sales are not revenue. A sale the server REJECTED keeps its
/// local status (`completed`) and still counts: it happened.
const List<String> kRevenueStatuses = [
  'completed',
  'partial_refund',
  'refunded',
];

/// Exact integer minor units from a decimal TEXT column.
///
/// Each stored value (money: at most 2 decimals, quantity: at most 3) is
/// rounded to an INTEGER on its own row, which is exact for any value below
/// ~10^13, and only integers are summed. No floating-point accumulation.
String _cents(String col) => 'CAST(ROUND(CAST($col AS REAL) * 100) AS INTEGER)';
String _milli(String col) =>
    'CAST(ROUND(CAST($col AS REAL) * 1000) AS INTEGER)';

/// Reactive dashboard from the local sales tables (authoritative when the
/// sync engine is on). Mirrors `DashboardSummaryView` field by field so the
/// existing Home UI renders unchanged.
class LocalDashboardQueries {
  LocalDashboardQueries({
    required OfflineDb db,
    required DbChangeNotifier notifier,
    required BusinessClock clock,
    String? Function()? tenantId,
    Stream<Object?>? tenantChanges,
  }) : _tenantChanges = tenantChanges,
       _db = db,
       _notifier = notifier,
       _clock = clock,
       _tenantId = tenantId ?? _noTenant;

  final OfflineDb _db;
  final DbChangeNotifier _notifier;
  final BusinessClock _clock;

  /// Active business (tenant) id; only its shops' sales are visible.
  final String? Function() _tenantId;

  static String? _noTenant() => null;

  /// Fires when the active business may have changed (auth state): live
  /// streams re-evaluate, so "nothing visible yet" is never permanent.
  final Stream<Object?>? _tenantChanges;

  /// Pulled refunds (`RefundApplier`, DB v11).
  static const String refundsTable = 'sale_refunds';

  static const Set<String> watchedTables = {
    'sales',
    'sale_items',
    'sale_payments',
    'products',
    // Visibility depends on the active business's shops (re-login: the
    // bootstrap fills `shops` after the first value).
    'shops',
    refundsTable,
  };

  /// "Today" in the business timezone, re-evaluated on every change and at
  /// each hour boundary (sparkline grows, midnight rolls the day over).
  /// The first value comes straight from SQLite.
  Stream<DashboardSummary> watchToday({
    required String? shopId,
    String currency = 'SDG',
    String? businessId,
    String? shiftCashierId,
    int topSellersLimit = 5,
  }) {
    late final StreamController<DashboardSummary> out;
    Timer? tick;
    StreamSubscription<DashboardSummary>? inner;
    StreamSubscription<Object?>? tenantSub;
    StreamSubscription<Object?>? zoneSub;

    void start() {
      final now = _clock.now();
      final timezone = _clock.zone;
      inner?.cancel();
      inner = watchDay(
        day: _clock.dayOf(now),
        shopId: shopId,
        timezone: timezone,
        currency: currency,
        businessId: businessId,
        shiftCashierId: shiftCashierId,
        topSellersLimit: topSellersLimit,
      ).listen(out.add, onError: out.addError);
      final local = _clock.toBusinessWallTime(now);
      final toNextHour = Duration(
        microseconds:
            Duration.microsecondsPerHour -
            (local.minute * Duration.microsecondsPerMinute +
                local.second * Duration.microsecondsPerSecond +
                local.millisecond * 1000 +
                local.microsecond),
      );
      tick?.cancel();
      tick = Timer(toNextHour + const Duration(milliseconds: 50), start);
    }

    out = StreamController<DashboardSummary>(
      onListen: () {
        tenantSub = _tenantChanges?.listen((_) => start());
        // The business zone can arrive after the first value (the business
        // row syncs in): "today" is re-cut in the new zone.
        zoneSub = _clock.zoneChanges.listen((_) => start());
        start();
      },
      onCancel: () async {
        tick?.cancel();
        await tenantSub?.cancel();
        await zoneSub?.cancel();
        await inner?.cancel();
      },
    );
    return out.stream;
  }

  /// One fixed business [day].
  Stream<DashboardSummary> watchDay({
    required BusinessDay day,
    required String? shopId,
    required String timezone,
    String currency = 'SDG',
    String? businessId,
    String? shiftCashierId,
    int topSellersLimit = 5,
  }) => _notifier.watch(
    tables: watchedTables,
    query: () => summaryFor(
      day: day,
      shopId: shopId,
      timezone: timezone,
      currency: currency,
      businessId: businessId,
      shiftCashierId: shiftCashierId,
      topSellersLimit: topSellersLimit,
    ),
  );

  Future<DashboardSummary> summaryFor({
    required BusinessDay day,
    required String? shopId,
    required String timezone,
    String currency = 'SDG',
    String? businessId,
    String? shiftCashierId,
    int topSellersLimit = 5,
  }) async {
    final db = await _db.database;
    final now = _clock.now().toUtc();
    final range = day.utcTextRange(timezone);
    final tenant = _tenantId();
    final w = RevenueWhere(range.start, range.end, shopId, tenant);
    final rev = saleRevenueCentsSql();

    // ── Today aggregates (gross/cash/bankak on the revenue basis) ─────────
    final agg = (await db.rawQuery('''
      SELECT COUNT(*) AS n,
        COALESCE(SUM($rev), 0) AS gross,
        COALESCE(MAX(s.sync_state != 'synced'), 0) AS unsynced
      FROM sales s WHERE ${w.sql}
    ''', w.args)).single;
    final count = _int(agg['n']);
    final gross = _int(agg['gross']);
    final unsynced = _int(agg['unsynced']) > 0;

    final methods = await _byMethod(db, w);
    final breakdown = methods.items;
    final cash = methods.cents['cash'] ?? 0;
    final bankak = methods.cents['bankak'] ?? 0;
    final refunds = await refundsBetween(
      db,
      range.start,
      range.end,
      shopId,
      tenant,
    );

    // ── Shift (cashier role only, like the endpoint) ───────────────────────
    ShiftSalesSummary shift = const ShiftSalesSummary(
      mode: 'inferred',
      cashierId: null,
      cashierName: null,
      shiftStartedAt: null,
      grossSalesAmount: 0,
      salesCount: 0,
      averageSaleAmount: 0,
    );
    if (shiftCashierId != null) {
      final r = (await db.rawQuery(
        '''
        SELECT MIN(s.occurred_at) AS started, COALESCE(SUM($rev), 0) AS gross,
          COUNT(*) AS n
        FROM sales s WHERE ${w.sql} AND s.cashier_id = ?
      ''',
        [...w.args, shiftCashierId],
      )).single;
      final g = _int(r['gross']);
      final n = _int(r['n']);
      final started = r['started'] as String?;
      shift = ShiftSalesSummary(
        mode: 'inferred',
        cashierId: shiftCashierId,
        cashierName: null,
        shiftStartedAt: started == null
            ? null
            : DateTime.tryParse(started)?.toUtc().toIso8601String(),
        grossSalesAmount: _money(g),
        salesCount: n,
        averageSaleAmount: _money(_avg(g, n)),
      );
    }

    // ── Hourly sparkline (business-timezone hours, zero-filled) ───────────
    final off =
        ((BusinessDay.offsetOf(timezone).inMinutes % 1440) + 1440) % 1440;
    final hourly = await db.rawQuery('''
      SELECT ((CAST(substr(s.occurred_at, 12, 2) AS INTEGER) * 60
          + CAST(substr(s.occurred_at, 15, 2) AS INTEGER) + $off) / 60) % 24
          AS h,
        SUM($rev) AS amount, COUNT(*) AS n
      FROM sales s WHERE ${w.sql}
      GROUP BY h
    ''', w.args);
    final today = BusinessDay.of(now, timezone);
    final maxHour = day == today
        ? now.add(BusinessDay.offsetOf(timezone)).hour
        : 23;
    // The endpoint only buckets hours up to "now", silently dropping sales
    // stamped later today (another device's clock ahead). Here they are
    // folded into the last bucket so the bars always add up to gross.
    final byHour = <int, (int, int)>{};
    for (final r in hourly) {
      final h = _int(r['h']) > maxHour ? maxHour : _int(r['h']);
      final old = byHour[h] ?? (0, 0);
      byHour[h] = (old.$1 + _int(r['amount']), old.$2 + _int(r['n']));
    }
    // Refunds leave the hour they were given in, so the bars add up to the
    // net headline and a refund hour hangs below zero.
    final refundRows = await refundsListedBetween(
      db,
      range.start,
      range.end,
      shopId,
      tenant,
    );
    for (final r in refundRows) {
      final at = DateTime.tryParse(r.at);
      if (at == null) continue;
      final hr = at.toUtc().add(BusinessDay.offsetOf(timezone)).hour;
      final h = hr > maxHour ? maxHour : hr;
      final old = byHour[h] ?? (0, 0);
      byHour[h] = (old.$1 - r.cents, old.$2);
    }
    final points = [
      for (var h = 0; h <= maxHour; h++)
        SparklinePoint(
          label: _hourLabel(h),
          amount: _money(byHour[h]?.$1 ?? 0),
          salesCount: byHour[h]?.$2 ?? 0,
        ),
    ];
    final firstHour = byHour.isEmpty
        ? null
        : _hourLabel(byHour.keys.reduce((a, b) => a < b ? a : b));

    // ── Top sellers: product lines by Σ quantity (then product id) ────────
    final top = await db.rawQuery('''
      SELECT i.product_id AS pid,
        SUM(${_milli('i.quantity')}) AS q,
        SUM(${_cents('i.line_total')}) AS a,
        MAX(i.product_name) AS line_name,
        p.name AS name, p.thumbnail_url AS thumb
      FROM sales s
        JOIN sale_items i ON i.sale_id = s.id
        LEFT JOIN products p ON p.id = i.product_id
      WHERE ${w.sql} AND i.is_custom = 0 AND i.product_id IS NOT NULL
      GROUP BY i.product_id
    ''', w.args);
    // Phase 4: subtract returned quantity/amount of refund items dated in
    // the window (endpoint: SaleRefundItem by refund.created_at).
    final returned = await refundedByProduct(
      db,
      range.start,
      range.end,
      shopId,
      tenant,
    );
    final ranked =
        [
          for (final r in top)
            if (_int(r['q']) - (returned['${r['pid']}']?.qty ?? 0) > 0)
              {
                ...r,
                'q': _int(r['q']) - (returned['${r['pid']}']?.qty ?? 0),
                'a': _int(r['a']) - (returned['${r['pid']}']?.cents ?? 0),
              },
        ]..sort((x, y) {
          final c = _int(y['q']).compareTo(_int(x['q']));
          return c != 0 ? c : '${x['pid']}'.compareTo('${y['pid']}');
        });
    final topSellers = [
      for (final r in ranked.take(topSellersLimit))
        TopSeller(
          productId: '${r['pid']}',
          // Current catalog name like the endpoint; a product not (yet) in
          // the local catalog keeps its line snapshot name.
          name: (r['name'] as String?)?.trim().isNotEmpty == true
              ? r['name'] as String
              : (r['line_name'] as String? ?? ''),
          quantitySold: _int(r['q']) / 1000,
          grossAmount: _money(_int(r['a'])),
          thumbnailUrl: r['thumb'] as String?,
        ),
    ];

    // ── Custom-amount lines (count = lines, like the endpoint) ────────────
    final custom = (await db.rawQuery('''
      SELECT COALESCE(SUM(${_cents('i.line_total')}), 0) AS a, COUNT(*) AS n
      FROM sales s JOIN sale_items i ON i.sale_id = s.id
      WHERE ${w.sql} AND i.is_custom = 1
    ''', w.args)).single;

    // ── Comparison with the previous business day ──────────────────────────
    final prev = day.addDays(-1);
    final prevRange = prev.utcTextRange(timezone);
    final start = day.startUtc(timezone);
    final elapsed = day == today
        ? now.difference(start)
        : const Duration(days: 1);
    final cut = BusinessDay.utcText(prev.startUtc(timezone).add(elapsed));
    final pw = RevenueWhere(prevRange.start, prevRange.end, shopId, tenant);
    final p = (await db.rawQuery(
      '''
      SELECT COUNT(*) AS n, COALESCE(SUM($rev), 0) AS gross,
        COALESCE(SUM(CASE WHEN s.occurred_at < ? THEN $rev END), 0) AS same
      FROM sales s WHERE ${pw.sql}
    ''',
      [cut, ...pw.args],
    )).single;
    final prevCount = _int(p['n']);

    return DashboardSummary(
      serverTime: null,
      timezone: timezone,
      currency: currency,
      scope: DashboardScope(
        businessId: businessId,
        shopId: shopId,
        shopName: null,
      ),
      today: TodaySalesSummary(
        date: day.iso,
        grossSalesAmount: _money(gross),
        netSalesAmount: _money(gross - refunds.amount),
        salesCount: count,
        averageSaleAmount: _money(_avg(gross, count)),
        refundAmount: _money(refunds.amount),
        refundCount: refunds.count,
        cashAmount: _money(cash),
        bankakAmount: _money(bankak),
        otherAmount: _money(gross - cash - bankak),
        paymentBreakdown: breakdown,
        refundCashAmount: _money(refunds.cash),
        refundBankakAmount: _money(refunds.bankak),
        customAmount: _money(_int(custom['a'])),
        customCount: _int(custom['n']),
        comparison: prevCount == 0
            ? null
            : SalesComparison(
                date: prev.iso,
                grossSalesAmount: _money(_int(p['gross'])),
                salesCount: prevCount,
                grossSalesAmountSameTime: _money(_int(p['same'])),
              ),
      ),
      shift: shift,
      sparkline: SparklineSummary(
        interval: 'hour',
        points: points,
        firstSaleHour: firstHour,
      ),
      topSellers: topSellers,
      sync: DashboardSyncInfo(
        includesPendingOfflineSales: unsynced,
        lastCalculatedAt: now.toIso8601String(),
      ),
      source: DashboardSummarySource.remote,
      includesLocalPendingSales: unsynced,
    );
  }

  /// Revenue cents and sale counts per payment method for the sales [w]
  /// selects, a split sale already shared over its parts (see [_byMethod]).
  /// The one place Home and Reports get their method split from.
  static Future<({Map<String, int> cents, Map<String, int> counts})>
  salesByMethod(Database db, RevenueWhere w) async {
    final cents = <String, int>{};
    final counts = <String, int>{};

    final plain = await db.rawQuery('''
      SELECT s.payment_method AS m, SUM(${saleRevenueCentsSql()}) AS a,
        COUNT(*) AS n
      FROM sales s WHERE ${w.sql} AND COALESCE(s.payment_method, '') != 'split'
      GROUP BY s.payment_method
    ''', w.args);
    for (final r in plain) {
      final m = (r['m'] as String?) ?? '';
      cents[m] = (cents[m] ?? 0) + _int(r['a']);
      counts[m] = (counts[m] ?? 0) + _int(r['n']);
    }

    final splitSales = await db.rawQuery('''
      SELECT s.id AS id, ${saleRevenueCentsSql()} AS a
      FROM sales s WHERE ${w.sql} AND s.payment_method = 'split'
    ''', w.args);
    final parts = await _partsOf(db, [
      for (final r in splitSales) r['id'] as String,
    ]);
    for (final sale in splitSales) {
      final revenue = _int(sale['a']);
      final shares = _share(revenue, parts['${sale['id']}'] ?? const []);
      if (shares.isEmpty) {
        cents['split'] = (cents['split'] ?? 0) + revenue;
        counts['split'] = (counts['split'] ?? 0) + 1;
        continue;
      }
      shares.forEach((m, c) {
        cents[m] = (cents[m] ?? 0) + c;
        counts[m] = (counts[m] ?? 0) + 1;
      });
    }
    return (cents: cents, counts: counts);
  }

  /// The payment parts of [saleIds] as weights (cents tendered per method).
  static Future<Map<String, List<({String method, int weight})>>> _partsOf(
    Database db,
    List<String> saleIds,
  ) async {
    final parts = <String, List<({String method, int weight})>>{};
    const chunk = 400; // stays under SQLite's bound-variable limit
    for (var i = 0; i < saleIds.length; i += chunk) {
      final ids = saleIds.skip(i).take(chunk).toList();
      final rows = await db.rawQuery(
        'SELECT p.sale_id AS sid, p.method AS m, ${_cents('p.amount')} AS w '
        'FROM sale_payments p '
        'WHERE p.sale_id IN (${List.filled(ids.length, '?').join(',')}) '
        'ORDER BY p.sale_id, p.position',
        ids,
      );
      for (final r in rows) {
        (parts['${r['sid']}'] ??= []).add((
          method: (r['m'] as String?) ?? '',
          weight: _int(r['w']),
        ));
      }
    }
    return parts;
  }

  /// Refund cents per payment method for rows of (sale id, method, cents).
  /// A refund whose method is `split` (a pulled refund with no method of its
  /// own, on a split sale) is paid back through the sale's parts, in the same
  /// proportion the sale was paid in.
  static Future<Map<String, int>> refundCentsByMethod(
    Database db,
    List<({String saleId, String method, int cents})> rows,
  ) async {
    final parts = await _partsOf(db, [
      for (final r in rows)
        if (r.method == 'split') r.saleId,
    ]);
    final out = <String, int>{};
    for (final r in rows) {
      final shares = r.method == 'split'
          ? _share(r.cents, parts[r.saleId] ?? const [])
          : const <String, int>{};
      if (shares.isEmpty) {
        out[r.method] = (out[r.method] ?? 0) + r.cents;
        continue;
      }
      shares.forEach((m, c) => out[m] = (out[m] ?? 0) + c);
    }
    return out;
  }

  /// Every method with sales on the revenue basis, ordered like the endpoint
  /// (`-amount, payment_method`).
  ///
  /// `split` is how the sale was rung up, not a way of paying: the money
  /// still came in as cash / Bankak / ... So a split sale's revenue is shared
  /// over its `sale_payments` parts in proportion to what each part paid
  /// (the parts include tax and exclude the discount, the revenue does not,
  /// so the parts are weights, never amounts). The shares add up to the sale's
  /// revenue exactly. A split sale with no readable parts stays a `split` row
  /// rather than vanishing.
  Future<({List<PaymentBreakdownItem> items, Map<String, int> cents})>
  _byMethod(Database db, RevenueWhere w) async {
    final t = await salesByMethod(db, w);
    final cents = t.cents;
    final counts = t.counts;

    final order = cents.keys.toList()
      ..sort((x, y) {
        final c = cents[y]!.compareTo(cents[x]!);
        return c != 0 ? c : x.compareTo(y);
      });
    return (
      items: [
        for (final m in order)
          PaymentBreakdownItem(
            method: m,
            amount: _money(cents[m]!),
            count: counts[m] ?? 0,
          ),
      ],
      cents: cents,
    );
  }

  /// [total] cents shared over [parts] by weight (largest remainder, so the
  /// shares add up to [total] exactly). Empty when there is nothing to weigh.
  static Map<String, int> _share(
    int total,
    List<({String method, int weight})> parts,
  ) {
    final weights = <String, int>{};
    for (final p in parts) {
      if (p.weight > 0) weights[p.method] = (weights[p.method] ?? 0) + p.weight;
    }
    final sum = weights.values.fold<int>(0, (a, b) => a + b);
    if (sum <= 0) return const {};

    final out = <String, int>{};
    final rest = <String, int>{};
    var given = 0;
    weights.forEach((m, w) {
      final exact = BigInt.from(total) * BigInt.from(w);
      final floor = (exact ~/ BigInt.from(sum)).toInt();
      out[m] = floor;
      rest[m] = (exact % BigInt.from(sum)).toInt();
      given += floor;
    });
    final byRest = weights.keys.toList()
      ..sort((x, y) {
        final c = rest[y]!.compareTo(rest[x]!);
        return c != 0 ? c : x.compareTo(y);
      });
    for (var i = 0; given < total && i < byRest.length; i++, given++) {
      out[byRest[i]] = out[byRest[i]]! + 1;
    }
    return out;
  }

  /// Refunds made on this device count as soon as they are saved (pending);
  /// a voided (`sync_state = 'rejected'`) refund counts for nothing.
  ///
  /// Refunds are subtracted on the REFUND date (endpoint: SaleRefund by
  /// `created_at` in the window, method of the original sale). Rows come
  /// from `RefundApplier`: `sale_refunds(id, sale_id, shop_id, total TEXT,
  /// occurred_at TEXT UTC ISO, method, json)`, where the `occurred_at`
  /// column holds the BE refund `created_at` (the date the endpoint
  /// windows on), not the feed's own `occurred_at`. A missing table
  /// returns zero and never fails.
  static Future<RefundTotals> refundsBetween(
    Database db,
    String start,
    String end,
    String? shopId,
    String? tenant,
  ) async {
    if (!await _refundsTableExists(db)) return const RefundTotals(0, 0, 0, 0);
    final w = _refundWhere(start, end, shopId, tenant);
    final rows = await db.rawQuery('''
      SELECT r.sale_id AS sid, COALESCE(r.method, s.payment_method) AS m,
        ${_cents('r.total')} AS c
      FROM $refundsTable r LEFT JOIN sales s ON s.id = r.sale_id
      WHERE ${w.sql}
    ''', w.args);
    final byMethod = await refundCentsByMethod(db, [
      for (final r in rows)
        (saleId: '${r['sid']}', method: '${r['m'] ?? ''}', cents: _int(r['c'])),
    ]);
    return RefundTotals(
      rows.fold<int>(0, (a, r) => a + _int(r['c'])),
      rows.length,
      byMethod['cash'] ?? 0,
      byMethod['bankak'] ?? 0,
    );
  }

  /// The refunds [refundsBetween] totals, one per row: refund instant (UTC
  /// text) and amount in cents. Lets a report bucket them by business day.
  static Future<List<({String at, int cents})>> refundsListedBetween(
    Database db,
    String start,
    String end,
    String? shopId,
    String? tenant,
  ) async {
    if (!await _refundsTableExists(db)) return const [];
    final w = _refundWhere(start, end, shopId, tenant);
    final rows = await db.rawQuery(
      'SELECT r.occurred_at AS at, ${_cents('r.total')} AS cents '
      'FROM $refundsTable r WHERE ${w.sql}',
      w.args,
    );
    return [for (final r in rows) (at: '${r['at']}', cents: _int(r['cents']))];
  }

  /// The window's refunds as a list, newest first: id, sale, instant (UTC
  /// text), method, cents and the sale's receipt number. For the report's
  /// returns drill-down.
  static Future<
    List<
      ({
        String id,
        String saleId,
        String at,
        String method,
        int cents,
        String? receipt,
      })
    >
  >
  refundRowsBetween(
    Database db,
    String start,
    String end,
    String? shopId,
    String? tenant,
  ) async {
    if (!await _refundsTableExists(db)) return const [];
    final w = _refundWhere(start, end, shopId, tenant);
    final rows = await db.rawQuery(
      'SELECT r.id AS id, r.sale_id AS sid, r.occurred_at AS at, '
      'COALESCE(r.method, s.payment_method) AS m, ${_cents('r.total')} AS c, '
      's.receipt_number AS receipt '
      'FROM $refundsTable r LEFT JOIN sales s ON s.id = r.sale_id '
      'WHERE ${w.sql} ORDER BY r.occurred_at DESC',
      w.args,
    );
    return [
      for (final r in rows)
        (
          id: '${r['id']}',
          saleId: '${r['sid']}',
          at: '${r['at']}',
          method: '${r['m'] ?? ''}',
          cents: _int(r['c']),
          receipt: r['receipt'] as String?,
        ),
    ];
  }

  /// What the window's refunds took back, per product: quantity in
  /// thousandths and amount in cents. Lines come from each refund's `json`.
  static Future<Map<String, ({int qty, int cents})>> refundedByProduct(
    Database db,
    String start,
    String end,
    String? shopId,
    String? tenant,
  ) async {
    final out = <String, ({int qty, int cents})>{};
    if (!await _refundsTableExists(db)) return out;
    final w = _refundWhere(start, end, shopId, tenant);
    final rows = await db.rawQuery(
      'SELECT r.json AS json FROM $refundsTable r WHERE ${w.sql}',
      w.args,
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
          qty:
              old.qty +
              ((double.tryParse('${it['quantity']}') ?? 0) * 1000).round(),
          cents:
              old.cents +
              ((double.tryParse('${it['amount']}') ?? 0) * 100).round(),
        );
      }
    }
    if (lines.isEmpty) return out;
    final ids = lines.keys.toList();
    for (var i = 0; i < ids.length; i += 500) {
      final chunk = ids.sublist(i, i + 500 > ids.length ? ids.length : i + 500);
      final found = await db.rawQuery(
        'SELECT i.id AS id, i.product_id AS pid FROM sale_items i '
        'WHERE i.is_custom = 0 AND i.product_id IS NOT NULL AND i.id IN '
        '(${List.filled(chunk.length, '?').join(',')})',
        chunk,
      );
      for (final f in found) {
        final v = lines['${f['id']}']!;
        final old = out['${f['pid']}'] ?? (qty: 0, cents: 0);
        out['${f['pid']}'] = (qty: old.qty + v.qty, cents: old.cents + v.cents);
      }
    }
    return out;
  }

  static Future<bool> _refundsTableExists(Database db) async =>
      (await db.rawQuery(
        "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ?",
        [refundsTable],
      )).isNotEmpty;

  /// Counted refunds: dated inside [start, end), not voided, in a visible
  /// shop (and [shopId] when given).
  static ({String sql, List<Object?> args}) _refundWhere(
    String start,
    String end,
    String? shopId,
    String? tenant,
  ) {
    final visible = SaleLocalStore.visibleShopSql('r.shop_id', tenant);
    return (
      sql:
          'r.occurred_at >= ? AND r.occurred_at < ? '
          "AND r.sync_state != 'rejected' "
          "${shopId == null ? '' : 'AND r.shop_id = ? '}"
          'AND ${visible.sql}',
      args: [start, end, ?shopId, ...visible.args],
    );
  }

  /// Average in cents, half away from zero (the endpoint rounds a float
  /// to 2 decimals; they can differ only on an exact half-cent tie).
  static int _avg(int cents, int n) => n == 0
      ? 0
      : ExactDecimal.divRoundHalfUp(BigInt.from(cents), BigInt.from(n)).toInt();

  /// The entity carries doubles: convert once, at the end, from exact cents.
  static double _money(int cents) => cents / 100;

  static int _int(Object? v) => v is int ? v : (v is num ? v.toInt() : 0);

  static String _hourLabel(int h) => '${h.toString().padLeft(2, '0')}:00';
}

/// The `sales s` filter shared by every revenue figure (Home and Reports):
/// business-day UTC range, revenue statuses, optional shop, tenant shops.
class RevenueWhere {
  RevenueWhere(String start, String end, String? shopId, String? tenantId)
    : this._(
        start,
        end,
        shopId,
        SaleLocalStore.visibleShopSql('s.shop_id', tenantId),
      );

  RevenueWhere._(
    String start,
    String end,
    String? shopId,
    ({String sql, List<Object?> args}) visible,
  ) : sql =
          's.occurred_at >= ? AND s.occurred_at < ? '
          "AND s.status IN ('${kRevenueStatuses.join("','")}')"
          '${shopId == null ? '' : ' AND s.shop_id = ?'}'
          ' AND ${visible.sql}',
      args = [start, end, ?shopId, ...visible.args];

  final String sql;
  final List<Object?> args;
}

class RefundTotals {
  const RefundTotals(this.amount, this.count, this.cash, this.bankak);

  final int amount;
  final int count;
  final int cash;
  final int bankak;
}
