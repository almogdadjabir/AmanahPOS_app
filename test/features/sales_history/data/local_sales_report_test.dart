import 'package:amana_pos/features/sales_history/data/models/sales_report_dto.dart';
import 'package:amana_pos/features/sales_history/data/local/local_sales_report.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../core/sync/support/test_db.dart';
import '../../dashboard/support/feed_sale.dart';
import '../../pos/support/sale_fixture.dart';

const _biz = '99999999-9999-4999-8999-999999999999';
const _tz = 'Africa/Khartoum';

void main() {
  late SaleFixture f;
  late LocalSalesReport report;

  setUp(() async {
    f = await SaleFixture.on(await openTestDb());
    await f.seedShop(kShop, businessId: _biz);
    report = LocalSalesReport(db: f.odb, tenantId: () => _biz);
  });

  tearDown(() async {
    f.notifier.dispose();
    await f.db.close();
  });

  Future<SalesReport> build() => report.build(
    from: DateTime(2026, 11, 28),
    to: DateTime(2026, 11, 29),
    timezone: _tz,
  );

  test('trend net subtracts refunds on the refund day, so it sums to the '
      'summary net', () async {
    await pullSale(f, 'a', feedSale('a', '2026-11-28T10:00:00Z'));
    await pullSale(f, 'b', feedSale('b', '2026-11-29T10:00:00Z'));
    await f.db.insert('sale_refunds', {
      'id': 'r1',
      'sale_id': 'a',
      'shop_id': kShop,
      'total': '300.00',
      'occurred_at': '2026-11-29T10:00:00Z',
      'method': 'cash',
      'sync_state': 'synced',
    });

    final r = await build();

    expect(r.summary.netSalesAmount, 1700);
    expect(r.trend.points.map((p) => p.netAmount), [1000, 700]);
    expect(
      r.trend.points.fold<double>(0, (s, p) => s + p.netAmount),
      r.summary.netSalesAmount,
    );
  });

  test('category totals keep revenue of items whose product is gone', () async {
    await f.db.insert('categories', {
      'id': 'c1',
      'name': 'Drinks',
      'json': '{}',
    });
    await f.db.update(
      'products',
      {'category_id': 'c1'},
      where: 'id = ?',
      whereArgs: [kP1],
    );
    await pullSale(f, 'a', feedSale('a', '2026-11-28T10:00:00Z'));
    await pullSale(f, 'b', feedSale('b', '2026-11-29T10:00:00Z'));
    await f.db.update(
      'sale_items',
      {'product_id': 'ghost'},
      where: 'sale_id = ?',
      whereArgs: ['b'],
    );

    final r = await build();

    expect(r.topCategories.map((c) => (c.name, c.grossAmount)), [
      ('Drinks', 1000),
      ('Uncategorized', 1000),
    ]);
    expect(
      r.topCategories.fold<double>(0, (s, c) => s + c.grossAmount),
      r.summary.grossSalesAmount,
    );
  });

  Future<void> refundHalfOfFirstLine(String sale, String at) async {
    final line = (await f.db.query(
      'sale_items',
      where: 'sale_id = ?',
      whereArgs: [sale],
      limit: 1,
    )).first;
    await f.db.insert('sale_refunds', {
      'id': 'r-$sale',
      'sale_id': sale,
      'shop_id': kShop,
      'total': '300.00',
      'occurred_at': at,
      'method': 'cash',
      'sync_state': 'synced',
      'json':
          '{"items":[{"sale_item":"${line['id']}","quantity":"1","amount":"300.00"}]}',
    });
  }

  test('a return comes off its payment method, product and category, so '
      'every block adds up to the net', () async {
    await pullSale(f, 'a', feedSale('a', '2026-11-28T10:00:00Z'));
    await pullSale(f, 'b', feedSale('b', '2026-11-29T10:00:00Z'));
    final before = await build();
    await refundHalfOfFirstLine('a', '2026-11-29T10:00:00Z');

    final r = await build();
    double sum(Iterable<double> v) => v.fold(0, (a, b) => a + b);

    expect(
      sum(r.paymentMethods.map((m) => m.amount)),
      r.summary.netSalesAmount,
    );
    expect(
      sum(r.topProducts.map((p) => p.grossAmount)),
      sum(before.topProducts.map((p) => p.grossAmount)) - 300,
    );
    expect(
      sum(r.topCategories.map((c) => c.grossAmount)),
      sum(before.topCategories.map((c) => c.grossAmount)) - 300,
    );
  });

  test('a day with only a return is not empty', () async {
    await pullSale(f, 'a', feedSale('a', '2026-11-20T10:00:00Z'));
    await refundHalfOfFirstLine('a', '2026-11-29T10:00:00Z');

    final r = await build();

    expect(r.summary.salesCount, 0);
    expect(r.isEmpty, isFalse);
    expect(r.summary.netSalesAmount, -300);
  });

  test('"within" stops the range that long after it starts', () async {
    await pullSale(f, 'a', feedSale('a', '2026-11-28T06:00:00Z'));
    await pullSale(f, 'b', feedSale('b', '2026-11-28T18:00:00Z'));

    final r = await report.build(
      from: DateTime(2026, 11, 28),
      to: DateTime(2026, 11, 28),
      timezone: _tz,
      // Khartoum is UTC+2: the day starts 22:00Z, so this ends at 10:00Z.
      within: const Duration(hours: 12),
    );

    expect(r.summary.salesCount, 1);
  });

  test('products that did not sell are listed apart', () async {
    await pullSale(f, 'a', feedSale('a', '2026-11-28T10:00:00Z'));
    await f.db.insert('products', {
      'id': 'idle',
      'name': 'Idle thing',
      'json': '{"is_active":true}',
    });
    await f.db.insert('products', {
      'id': 'off',
      'name': 'Retired thing',
      'json': '{"is_active": false}',
    });

    final r = await build();

    final names = r.unsoldProducts.map((p) => p.name);
    expect(names, contains('Idle thing'));
    expect(names, isNot(contains('Retired thing')));
  });
}
