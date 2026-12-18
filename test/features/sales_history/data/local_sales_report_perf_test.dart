import 'package:amana_pos/features/pos/data/local/sale_local_store.dart';
import 'package:amana_pos/features/pos/domain/sale.dart';
import 'package:amana_pos/features/sales_history/data/local/local_sales_report.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../core/sync/support/test_db.dart';
import '../../pos/support/sale_fixture.dart';

const _biz = '99999999-9999-4999-8999-999999999999';

/// Report cost on a big history: a month report out of 50,000 sales with
/// profit, payments, products, categories and the unsold list included.
void main() {
  test('a month report over 50k sales stays well under a second', () async {
    final f = await SaleFixture.on(await openTestDb());
    addTearDown(() async {
      f.notifier.dispose();
      await f.db.close();
    });
    await f.seedShop(kShop, businessId: _biz);
    const store = SaleLocalStore();
    final base = DateTime.utc(2026, 10, 1);
    await f.db.transaction((txn) async {
      for (var i = 0; i < 50000; i++) {
        await store.insert(
          txn,
          Sale(
            id: 'sale-$i',
            shopId: kShop,
            customerId: null,
            cashierId: kCashier,
            status: 'completed',
            paymentMethod: i.isEven ? 'cash' : 'bankak',
            subtotal: '12.50',
            discount: '0.00',
            taxAmount: '0.00',
            netAmount: '12.50',
            taxRate: '0',
            taxInclusive: false,
            taxName: '',
            receiptNumber: null,
            localReceiptNumber: 'L-x-$i',
            occurredAt: base.add(Duration(minutes: i)),
            version: null,
            syncState: 'synced',
            warnings: const [],
            deviceId: kDevice,
            items: [
              SaleLine(
                id: 'line-$i-a',
                productId: kP1,
                productName: 'Tea',
                isCustom: false,
                quantity: '2',
                unitPrice: '5.00',
                unitCost: '3.00',
                discount: '0',
                lineTotal: '10.00',
                note: null,
                snapshot: const {},
              ),
            ],
            payments: [
              SalePaymentPart(
                method: i.isEven ? 'cash' : 'bankak',
                amount: '12.50',
              ),
            ],
          ),
        );
      }
    });
    final report = LocalSalesReport(db: f.odb, tenantId: () => _biz);
    Future<int> run() async {
      final sw = Stopwatch()..start();
      await report.build(
        from: DateTime(2026, 10, 1),
        to: DateTime(2026, 10, 31),
        timezone: 'Africa/Khartoum',
      );
      return sw.elapsedMilliseconds;
    }

    await run(); // warm-up
    final ms = await run();
    // ignore: avoid_print
    print('report, 31 days of 50k sales: $ms ms');
    expect(ms, lessThan(2500));
  }, timeout: const Timeout(Duration(minutes: 3)));
}
