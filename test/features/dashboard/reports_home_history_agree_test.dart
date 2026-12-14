import 'package:amana_pos/core/sync/appliers/refund_applier.dart';
import 'package:amana_pos/core/sync/contract/sync_contract.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/core/time/business_day.dart';
import 'package:amana_pos/features/dashboard/data/local/local_dashboard_queries.dart';
import 'package:amana_pos/features/sales_history/data/local/local_sales_history.dart';
import 'package:amana_pos/features/sales_history/data/local/local_sales_report.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/sync/support/test_db.dart';
import '../pos/support/sale_fixture.dart';
import 'support/feed_sale.dart';

const _biz = '99999999-9999-4999-8999-999999999999';

const _tz = 'Africa/Khartoum';

/// Re-login on a fresh install: every sale arrives from the server feed.
/// Home, Reports and History must agree on what "today" and "revenue" are.
void main() {
  test('Home, Reports and History agree on pulled sales', () async {
    final f = await SaleFixture.on(await openTestDb());
    addTearDown(() async {
      f.notifier.dispose();
      await f.db.close();
    });
    await f.seedShop(kShop, businessId: _biz);
    final now = DateTime.utc(2026, 11, 29, 10, 30);
    // Today (Khartoum UTC+2): [2026-11-28T22:00Z, 2026-11-29T22:00Z).
    await pullSale(f, 'a', feedSale('a', '2026-11-29T10:00:00.123456Z'));
    await pullSale(
      f,
      'b',
      feedSale('b', '2026-11-28T22:30:00Z'),
    ); // 00:30 today
    await pullSale(f, 'c', {
      ...feedSale('c', '2026-11-29T09:00:00Z'),
      'status': 'cancelled',
    });
    await pullSale(f, 'd', feedSale('d', '2026-11-28T21:30:00Z')); // yesterday

    final q = LocalDashboardQueries(
      db: f.odb,
      notifier: f.notifier,
      clock: BusinessClock(timezone: () => _tz, now: () => now),
      tenantId: () => _biz,
    );
    final home = (await q.summaryFor(
      day: BusinessDay.of(now, _tz),
      shopId: null,
      timezone: _tz,
    )).today;
    final report = await LocalSalesReport(db: f.odb, tenantId: () => _biz)
        .build(
          from: DateTime(2026, 11, 29),
          to: DateTime(2026, 11, 29),
          timezone: _tz,
        );
    final history = await LocalSalesHistory(db: f.odb, tenantId: () => _biz)
        .page(
          page: 1,
          dateFrom: DateTime(2026, 11, 29),
          dateTo: DateTime(2026, 11, 29),
          timezone: _tz,
        );

    expect(home.salesCount, 2);
    expect(home.grossSalesAmount, 2000);
    expect(report.summary.salesCount, home.salesCount);
    expect(report.summary.grossSalesAmount, home.grossSalesAmount);
    expect(report.summary.netSalesAmount, home.netSalesAmount);
    expect(report.paymentMethods.single.amount, home.cashAmount);
    expect(report.trend.interval, 'hour');
    expect(report.trend.points[0].salesCount, 1); // 00:30 sale
    expect(report.trend.points[12].salesCount, 1); // 12:00 sale
    expect(report.topProducts.single.quantitySold, 4);
    // History lists the cancelled sale too (status is a badge, not a filter).
    expect(history.items.map((e) => e.id), containsAll(['a', 'b']));
    expect(history.totalCount, 3);
  });

  test('a multi-day report buckets by business day', () async {
    final f = await SaleFixture.on(await openTestDb());
    addTearDown(() async {
      f.notifier.dispose();
      await f.db.close();
    });
    await f.seedShop(kShop, businessId: _biz);
    await pullSale(f, 'a', feedSale('a', '2026-11-28T22:30:00Z')); // 29th 00:30
    await pullSale(f, 'd', feedSale('d', '2026-11-28T21:30:00Z')); // 28th 23:30

    final report = await LocalSalesReport(db: f.odb, tenantId: () => _biz)
        .build(
          from: DateTime(2026, 11, 28),
          to: DateTime(2026, 11, 29),
          timezone: _tz,
        );

    expect(report.trend.interval, 'day');
    expect(report.trend.points.map((p) => (p.label, p.salesCount)), [
      ('2026-11-28', 1),
      ('2026-11-29', 1),
    ]);
    expect(report.dayOfWeek.where((d) => d.salesCount > 0), hasLength(2));
  });

  test(
    'a split sale and its return reach Home, Reports and History alike',
    () async {
      final f = await SaleFixture.on(await openTestDb());
      addTearDown(() async {
        f.notifier.dispose();
        await f.db.close();
      });
      await f.seedShop(kShop, businessId: _biz);
      final now = DateTime.utc(2026, 11, 29, 10, 30);
      await pullSale(f, 's', {
        ...feedSale('s', '2026-11-29T10:00:00Z'),
        'payment_method': 'split',
        'payments': [
          {'method': 'cash', 'amount': '600.00'},
          {'method': 'bankak', 'amount': '400.00'},
        ],
      });
      // A refund with no method of its own, on the split sale.
      await f.db.transaction(
        (txn) => RefundApplier().apply(
          txn,
          PullChange(
            seq: 1,
            entity: 'refund',
            op: 'upsert',
            id: 'rf',
            version: 0,
            data: {
              'id': 'rf',
              'sale': 's',
              'shop': kShop,
              'reference': 'RF',
              'total': '500.00',
              'method': null,
              'notes': '',
              'refunded_by': null,
              'occurred_at': '2026-11-29T10:10:00Z',
              'created_at': '2026-11-29T10:10:00Z',
              'items': const [],
            },
          ),
        ),
      );

      final q = LocalDashboardQueries(
        db: f.odb,
        notifier: f.notifier,
        clock: BusinessClock(timezone: () => _tz, now: () => now),
        tenantId: () => _biz,
      );
      final home = (await q.summaryFor(
        day: BusinessDay.of(now, _tz),
        shopId: null,
        timezone: _tz,
      )).today;
      final report = await LocalSalesReport(db: f.odb, tenantId: () => _biz)
          .build(
            from: DateTime(2026, 11, 29),
            to: DateTime(2026, 11, 29),
            timezone: _tz,
          );
      final hist = LocalSalesHistory(db: f.odb, tenantId: () => _biz);
      Future<int?> listed(String m) async => (await hist.page(
        page: 1,
        paymentMethod: m,
        dateFrom: DateTime(2026, 11, 29),
        dateTo: DateTime(2026, 11, 29),
        timezone: _tz,
      )).totalCount;

      expect(home.paymentBreakdown.map((e) => e.method), ['cash', 'bankak']);
      expect(home.refundCashAmount, 300);
      expect(home.refundBankakAmount, 200);
      final byMethod = {
        for (final m in report.paymentMethods) m.method: m.amount,
      };
      expect(byMethod, {'cash': 300.0, 'bankak': 200.0}); // 600-300, 400-200
      expect(await listed('cash'), 1);
      expect(await listed('bankak'), 1);
      expect(await listed('split'), 1);
      expect(await listed('card'), 0);
    },
  );
}
