import 'package:amana_pos/core/sync/appliers/sale_applier.dart';
import 'package:amana_pos/core/sync/contract/sync_contract.dart';
import 'package:amana_pos/features/sales_history/domain/cancel_sale_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/sync/sale_applier_test.dart' show feedSale;
import '../../core/sync/support/test_db.dart';
import '../pos/support/sale_fixture.dart';

const _sale = '55555555-5555-4555-8555-555555555555';
const _cust = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';

/// Cancelling a credit sale must not leave an unexplained negative balance.
void main() {
  late SaleFixture f;
  late CancelSaleService svc;

  setUp(() async {
    f = await SaleFixture.on(await openTestDb());
    svc = CancelSaleService(writer: f.writer, now: () => f.clock);
    await f.db.transaction(
      (t) => SaleApplier().apply(
        t,
        PullChange(
          seq: 1,
          entity: 'sale',
          op: 'upsert',
          id: _sale,
          version: 1,
          data: feedSale(),
          shopId: kShop,
        ),
      ),
    );
    await f.db.update('sales', {
      'customer_id': _cust,
      'payment_method': 'credit',
    });
    await f.db.delete('sale_payments');
    await f.db.insert('sale_payments', {
      'sale_id': _sale,
      'position': 0,
      'method': 'credit',
      'amount': '7.50',
    });
  });
  tearDown(() async {
    f.notifier.dispose();
    await f.db.close();
  });

  Future<void> pay(String amount) => f.db.insert('debt_entries', {
    'id': 'd$amount',
    'customer_id': _cust,
    'kind': 'payment',
    'amount': amount,
    'occurred_at': '2026-11-16T10:00:00Z',
    'sync_state': 'synced',
  });

  test('unpaid credit sale cancels (debt disappears with it)', () async {
    expect(await svc.cancel(saleId: _sale), CancelOutcome.done);
  });

  test(
    'a customer who already paid blocks the cancel, nothing written',
    () async {
      await pay('3.00');
      expect(await svc.cancel(saleId: _sale), CancelOutcome.debtAlreadyPaid);
      expect((await f.db.query('sales')).single['status'], isNot('cancelled'));
      expect(await f.db.query('outbox'), isEmpty);
    },
  );
}
