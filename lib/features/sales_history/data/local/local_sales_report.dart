import 'package:sqflite/sqflite.dart';

import '../../../../core/offline/offline_db.dart';
import '../../../../core/time/business_day.dart';
import '../../../dashboard/data/local/local_dashboard_queries.dart';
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
  }) async {
    final first = BusinessDay.fromDate(from);
    final last = BusinessDay.fromDate(to);
    final start = first.utcTextRange(timezone).start;
    final end = last.utcTextRange(timezone).end;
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
    final byMethod = <String, _Tally>{};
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
      byMethod.putIfAbsent('${r['method'] ?? ''}', _Tally.new).add(cents);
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
            in byMethod.entries.toList()
              ..sort((a, b) => b.value.cents.compareTo(a.value.cents)))
          PaymentMethodBreakdown(
            method: e.key,
            amount: _money(e.value.cents),
            count: e.value.count,
          ),
      ],
      topProducts: await _topProducts(db, w),
      topCategories: await _topCategories(db, w),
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

  Future<List<SalesTopProduct>> _topProducts(
    Database db,
    RevenueWhere w,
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
      LIMIT $_topN
    ''', w.args);
    return [
      for (final r in rows)
        SalesTopProduct(
          productId: '${r['pid']}',
          name: (r['name'] as String?)?.trim().isNotEmpty == true
              ? r['name'] as String
              : (r['line_name'] as String? ?? ''),
          quantitySold: _int(r['q']) / 1000,
          grossAmount: _money(_int(r['a'])),
          thumbnailUrl: r['thumb'] as String?,
        ),
    ];
  }

  Future<List<SalesTopCategory>> _topCategories(
    Database db,
    RevenueWhere w,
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
      LIMIT $_topN
    ''', w.args);
    return [
      for (final r in rows)
        SalesTopCategory(
          categoryId: '${r['cid'] ?? ''}',
          name: (r['name'] as String?) ?? uncategorizedName,
          quantitySold: _int(r['q']) / 1000,
          grossAmount: _money(_int(r['a'])),
        ),
    ];
  }

  static const String _qty =
      'CAST(ROUND(CAST(i.quantity AS REAL) * 1000) AS INTEGER)';
  static const String _line =
      'CAST(ROUND(CAST(i.line_total AS REAL) * 100) AS INTEGER)';

  static String _hourLabel(int h) => '${h.toString().padLeft(2, '0')}:00';
  static double _money(int cents) => cents / 100;
  static int _int(Object? v) => v is int ? v : (v is num ? v.toInt() : 0);
}

class _Tally {
  int cents = 0;
  int count = 0;

  void add(int c) {
    cents += c;
    count++;
  }
}
