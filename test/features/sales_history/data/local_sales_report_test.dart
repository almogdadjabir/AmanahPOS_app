import 'package:amana_pos/features/dashboard/data/local/local_dashboard_queries.dart';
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

  test(
    'a method refunded more than it took is negative, with both parts '
    'exposed, and a refund with no method is "unknown", never cash',
    () async {
      await pullSale(f, 'a', feedSale('a', '2026-11-28T10:00:00Z'));
      await f.db.insert('sale_refunds', {
        'id': 'r1',
        'sale_id': 'a',
        'shop_id': kShop,
        'total': '1500.00',
        'occurred_at': '2026-11-29T10:00:00Z',
        'method': 'cash',
        'sync_state': 'synced',
      });
      await f.db.insert('sale_refunds', {
        'id': 'r2',
        'sale_id': 'zzz',
        'shop_id': kShop,
        'total': '50.00',
        'occurred_at': '2026-11-29T11:00:00Z',
        'method': '',
        'sync_state': 'synced',
      });

      final r = await build();
      final byMethod = {for (final p in r.paymentMethods) p.method: p};

      final cash = byMethod['cash']!;
      expect(cash.refunded, 1500);
      expect(cash.received - cash.refunded, cash.amount);
      expect(cash.amount, lessThan(0));
      expect(byMethod.containsKey(''), isFalse);
      expect(byMethod['unknown']!.amount, -50);
      expect(
        r.paymentMethods.fold<double>(0, (a, p) => a + p.amount),
        r.summary.netSalesAmount,
      );
    },
  );

  test(
    'gross profit uses stored line costs only and says how much it covers',
    () async {
      await pullSale(f, 'a', feedSale('a', '2026-11-28T10:00:00Z'));
      await pullSale(f, 'b', feedSale('b', '2026-11-29T10:00:00Z'));
      final lines = await f.db.query(
        'sale_items',
        where: 'sale_id = ?',
        whereArgs: ['a'],
      );
      final rev = lines.fold<double>(
        0,
        (a, l) => a + double.parse('${l['line_total']}'),
      );
      // Cost of 40% of each unit price on sale a; sale b has no cost at all.
      await f.db.update(
        'sale_items',
        {'unit_cost': null},
        where: 'sale_id = ?',
        whereArgs: ['b'],
      );
      var cost = 0.0;
      for (final l in lines) {
        final unit =
            double.parse('${l['line_total']}') /
            double.parse('${l['quantity']}') *
            0.4;
        cost += unit * double.parse('${l['quantity']}');
        await f.db.update(
          'sale_items',
          {'unit_cost': unit.toStringAsFixed(4)},
          where: 'id = ?',
          whereArgs: [l['id']],
        );
      }

      final r = await build();

      expect(r.profit, isNotNull);
      expect(r.profit!.costedSales, closeTo(rev, 0.01));
      expect(r.profit!.costOfGoods, closeTo(cost, 0.05));
      expect(r.profit!.margin, closeTo(0.6, 0.01));
      // b is the same size as a and has no cost: about half is covered.
      expect(r.profit!.coverage, closeTo(0.5, 0.01));
      // Round trip through the offline cache keeps it.
      final back = SalesReportDto.fromJson(r.toJson()).toDomain();
      expect(back.profit!.coverage, r.profit!.coverage);
    },
  );

  test('an unsold product says when it last sold, and never-sold is not a '
      'number', () async {
    var r = await build();
    final never = r.unsoldProducts.firstWhere((p) => p.productId == kP1);
    expect(never.daysSinceSold, isNull);

    await pullSale(f, 'old', feedSale('old', '2026-11-20T10:00:00Z'));
    r = await build();
    final old = r.unsoldProducts.firstWhere((p) => p.productId == kP1);
    expect(old.daysSinceSold, isNotNull);
    expect(old.daysSinceSold!, greaterThan(0));
  });

  test('stock to watch is read from the stock index', () async {
    final r = await build();
    expect(r.stockWatch, isNotNull);
    expect(r.stockWatch!.needsAttention, greaterThanOrEqualTo(0));
    // Survives the offline cache.
    final back = SalesReportDto.fromJson(r.toJson()).toDomain();
    expect(back.stockWatch!.negative, r.stockWatch!.negative);
  });

  test('a later cost or price change on the product does not rewrite the '
      'profit of sales already made (the line keeps its own cost)', () async {
    await pullSale(f, 'a', feedSale('a', '2026-11-28T10:00:00Z'));
    final before = (await build()).profit!;

    await f.db.update('products', {'cost_price': '999.00', 'price': '1.00'});

    final after = (await build()).profit!;
    expect(after.costOfGoods, before.costOfGoods);
    expect(after.costedSales, before.costedSales);
  });

  test('another shop of the business is not counted when one shop is '
      'asked for', () async {
    await pullSale(f, 'a', feedSale('a', '2026-11-28T10:00:00Z'));
    const other = 'shop-two';
    await f.seedShop(other, businessId: _biz);
    await pullSale(f, 'b', feedSale('b', '2026-11-29T10:00:00Z'));
    await f.db.update(
      'sales',
      {'shop_id': other},
      where: 'id = ?',
      whereArgs: ['b'],
    );

    final one = await report.build(
      from: DateTime(2026, 11, 28),
      to: DateTime(2026, 11, 29),
      timezone: _tz,
      shopId: kShop,
    );
    final all = await build();

    expect(one.summary.salesCount, 1);
    expect(all.summary.salesCount, 2);
    expect(
      one.summary.grossSalesAmount * 2,
      closeTo(all.summary.grossSalesAmount, 0.01),
    );
  });

  test('no stored cost means no profit figure, not zero cost', () async {
    await pullSale(f, 'a', feedSale('a', '2026-11-28T10:00:00Z'));
    await f.db.update('sale_items', {'unit_cost': null});
    expect((await build()).profit, isNull);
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

  test('the most returned products are listed with the quantity and amount '
      'taken back, and the category carries its own profit', () async {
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
    await refundHalfOfFirstLine('a', '2026-11-29T10:00:00Z');

    final r = await build();

    expect(r.returnedProducts, hasLength(1));
    expect(r.returnedProducts.first.amount, 300);
    expect(r.returnedProducts.first.quantity, 1);
    final cat = r.topCategories.firstWhere((c) => c.categoryId == 'c1');
    expect(cat.profit, isNotNull);
    expect(cat.profitCoverage, closeTo(1.0, 1e-9));
    // It survives the offline copy.
    final back = SalesReportDto.fromJson(r.toJson()).toDomain();
    expect(back.returnedProducts.first.amount, 300);
    expect(
      back.topCategories.firstWhere((c) => c.categoryId == 'c1').profit,
      cat.profit,
    );
  });

  test('the returns list holds each return of the period with its sale, '
      'newest first, and leaves out a voided one', () async {
    await pullSale(f, 'a', feedSale('a', '2026-11-20T10:00:00Z'));
    await refundHalfOfFirstLine('a', '2026-11-29T10:00:00Z');
    await f.db.insert('sale_refunds', {
      'id': 'r-void',
      'sale_id': 'a',
      'shop_id': kShop,
      'total': '50.00',
      'occurred_at': '2026-11-29T12:00:00Z',
      'method': 'cash',
      'sync_state': 'rejected',
      'json': '{"items":[]}',
    });

    final rows = await LocalDashboardQueries.refundRowsBetween(
      f.db,
      '2026-11-28T00:00:00Z',
      '2026-11-30T00:00:00Z',
      null,
      _biz,
    );

    expect(rows.map((r) => (r.id, r.saleId, r.cents)), [('r-a', 'a', 30000)]);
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
