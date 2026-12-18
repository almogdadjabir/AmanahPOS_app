import 'package:amana_pos/features/sales_history/data/local/local_sales_report.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../core/sync/support/test_db.dart';
import '../../dashboard/support/feed_sale.dart';
import '../../pos/support/sale_fixture.dart';

const _biz = '99999999-9999-4999-8999-999999999999';
const _tz = 'Africa/Khartoum';
const _day = '2026-11-28T10:00:00Z';

/// Scenario A of the financial QA: one ordinary day, every number known.
Map<String, dynamic> _sale(
  String id,
  String amount,
  String method,
  List<Map<String, String>> payments, {
  String? customer,
}) {
  final s = feedSale(id, _day);
  s['total_amount'] = amount;
  s['net_amount'] = amount;
  s['payment_method'] = method;
  s['customer'] = customer;
  s['payments'] = payments;
  final item = Map<String, dynamic>.from((s['items'] as List).single as Map);
  item['quantity'] = '1';
  item['unit_price'] = amount;
  item['subtotal'] = amount;
  s['items'] = [item];
  return s;
}

void main() {
  late SaleFixture f;

  setUp(() async {
    f = await SaleFixture.on(await openTestDb());
    await f.seedShop(kShop, businessId: _biz);
  });

  tearDown(() async {
    f.notifier.dispose();
    await f.db.close();
  });

  test('a complete business day reconciles', () async {
    await f.db.insert('customers', {'id': 'c1', 'name': 'Ali', 'json': '{}'});
    await pullSale(
      f,
      'cash',
      _sale('cash', '1000.00', 'cash', [
        {'method': 'cash', 'amount': '1000.00'},
      ]),
    );
    await pullSale(
      f,
      'bank',
      _sale('bank', '2000.00', 'bankak', [
        {'method': 'bankak', 'amount': '2000.00'},
      ]),
    );
    await pullSale(
      f,
      'cred',
      _sale('cred', '1500.00', 'credit', [
        {'method': 'credit', 'amount': '1500.00'},
      ], customer: 'c1'),
    );
    await pullSale(
      f,
      'split',
      _sale('split', '1000.00', 'split', [
        {'method': 'cash', 'amount': '400.00'},
        {'method': 'bankak', 'amount': '600.00'},
      ]),
    );
    for (final r in [
      ('r1', 'cash', '200.00', 'cash'),
      ('r2', 'bank', '300.00', 'bankak'),
    ]) {
      await f.db.insert('sale_refunds', {
        'id': r.$1,
        'sale_id': r.$2,
        'shop_id': kShop,
        'total': r.$3,
        'occurred_at': _day,
        'method': r.$4,
        'sync_state': 'synced',
      });
    }
    await f.db.insert('debt_entries', {
      'id': 'p1',
      'customer_id': 'c1',
      'kind': 'payment',
      'amount': '500.00',
      'method': 'cash',
      'occurred_at': _day,
      'sync_state': 'synced',
    });
    await f.db.insert('debt_entries', {
      'id': 'w1',
      'customer_id': 'c1',
      'kind': 'writeoff',
      'amount': '100.00',
      'note': 'uncollectable',
      'occurred_at': _day,
      'sync_state': 'synced',
    });

    final r = await LocalSalesReport(db: f.odb, tenantId: () => _biz).build(
      from: DateTime(2026, 11, 28),
      to: DateTime(2026, 11, 28),
      timezone: _tz,
    );

    expect(r.summary.grossSalesAmount, 5500);
    expect(r.summary.refundAmount, 500);
    expect(r.summary.netSalesAmount, 5000);
    final m = {for (final p in r.paymentMethods) p.method: p};
    expect(m['cash']!.received, 1400);
    expect(m['bankak']!.received, 2600);
    expect(m['credit']!.received, 1500);
    expect(m['cash']!.amount, 1200);
    expect(m['bankak']!.amount, 2300);
    expect(m.containsKey('split'), isFalse);
    // The payment rows add up to the net.
    expect(
      r.paymentMethods.fold<double>(0, (a, p) => a + p.amount),
      r.summary.netSalesAmount,
    );

    final c = r.collections!;
    expect(c.repayments, 500);
    expect(c.writeOffs, 100);
    expect(c.owedNow, 900);
    // Collected = paid for sales after returns + repayments; credit and the
    // write-off are not money.
    final paidForSales = r.paymentMethods
        .where((p) => p.method != 'credit')
        .fold<double>(0, (a, p) => a + p.amount);
    expect(paidForSales + c.repayments, 4000);
    // A repayment never became revenue.
    expect(r.summary.grossSalesAmount, isNot(6000));
  });

  test('scenario B: a negative day keeps every part visible', () async {
    await f.db.insert('customers', {'id': 'c1', 'name': 'Ali', 'json': '{}'});
    // The earlier sale refunded today was made the day before.
    final old = _sale('old', '6000.00', 'cash', [
      {'method': 'cash', 'amount': '6000.00'},
    ]);
    old['occurred_at'] = '2026-11-27T10:00:00Z';
    old['created_at'] = '2026-11-27T10:00:00Z';
    old['received_at'] = '2026-11-27T10:00:00Z';
    await pullSale(f, 'old', old);
    await pullSale(
      f,
      'c',
      _sale('c', '1079.13', 'cash', [
        {'method': 'cash', 'amount': '1079.13'},
      ]),
    );
    await pullSale(
      f,
      'b',
      _sale('b', '594.11', 'bankak', [
        {'method': 'bankak', 'amount': '594.11'},
      ]),
    );
    await pullSale(
      f,
      'k',
      _sale('k', '705.94', 'credit', [
        {'method': 'credit', 'amount': '705.94'},
      ], customer: 'c1'),
    );
    await f.db.insert('sale_refunds', {
      'id': 'r1',
      'sale_id': 'old',
      'shop_id': kShop,
      'total': '5280.00',
      'occurred_at': _day,
      'method': 'cash',
      'sync_state': 'synced',
    });

    final r = await LocalSalesReport(db: f.odb, tenantId: () => _biz).build(
      from: DateTime(2026, 11, 28),
      to: DateTime(2026, 11, 28),
      timezone: _tz,
    );

    expect(r.summary.grossSalesAmount, closeTo(2379.18, 0.001));
    expect(r.summary.refundAmount, 5280);
    expect(r.summary.netSalesAmount, closeTo(-2900.82, 0.001));
    final cash = r.paymentMethods.firstWhere((p) => p.method == 'cash');
    expect(cash.received, closeTo(1079.13, 0.001));
    expect(cash.refunded, 5280);
    expect(cash.amount, closeTo(-4200.87, 0.001));
    // The hourly trend carries the whole day as one negative total too.
    expect(
      r.trend.points.fold<double>(0, (a, p) => a + p.netAmount),
      closeTo(-2900.82, 0.001),
    );
    expect(r.isEmpty, isFalse);
  });
}
