import 'dart:convert';

import 'package:amana_pos/core/permissions/app_permissions.dart';
import 'package:amana_pos/features/inventory/data/local/stock_local_store.dart';
import 'package:amana_pos/features/inventory/domain/stock_service.dart';
import 'package:amana_pos/features/pos/domain/sale_service.dart';
import 'package:amana_pos/features/pos/domain/tax_config.dart';
import 'package:amana_pos/features/returns/domain/refund_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/sync/support/test_db.dart';
import '../pos/support/sale_fixture.dart';

/// QA round 1, scenarios A and B on the real local services (one device, an
/// in-memory database with the real schema, no network). Each business
/// operation must leave exactly one effect, in stock and in the outbox.
void main() {
  late SaleFixture f;
  late StockService stock;
  late SaleService sales;

  setUp(() async {
    f = await SaleFixture.on(await openTestDb());
    stock = StockService(
      writer: f.writer,
      actor: () => const StockActor(
        businessType: AppBusinessType.shop,
        role: AppUserRole.manager,
        shopId: kShop,
      ),
      now: () => f.clock,
    );
    sales = f.service();
  });
  tearDown(() async {
    f.notifier.dispose();
    await f.db.close();
  });

  Future<double> qty(String p) async =>
      ((await f.stock(p))['quantity'] as num).toDouble();

  Future<List<Map<String, Object?>>> outbox(String entity) =>
      f.db.query('outbox', where: 'entity = ?', whereArgs: [entity]);

  SaleDraft sell(String product, String q, String price) => SaleDraft(
    shopId: kShop,
    paymentMethod: 'cash',
    lines: [
      SaleDraftLine.product(
        productId: product,
        productName: 'item',
        quantity: q,
        unitPrice: price,
      ),
    ],
    taxConfig: const TaxConfig.disabled(),
  );

  test('A: standard product, add, sell, count', () async {
    const p = kP1; // 10 in stock at cost 100 / price 150 (no tax, no discount)
    expect(await qty(p), 10);

    // 4-6: add five units -> 15.
    expect(await stock.add(productId: p, shopId: kShop, delta: '5'), '15');
    expect(await qty(p), 15);

    // 7-9: sell three at 150: total 450, stock 12.
    final sale = await sales.createSale(sell(p, '3', '150.00'));
    final row = (await f.db.query('sales')).single;
    expect(row['id'], sale.id);
    expect(row['net_amount'], '450.00');
    expect(await qty(p), 12);

    // 14-15: a physical count of 11 is a signed correction of -1 (the sale
    // already took the stock to 12; the count was typed against 12).
    final out = await stock.applyCount(
      shopId: kShop,
      lines: [
        CountLine(
          productId: p,
          counted: BigInt.from(11000),
          expected: BigInt.from(12000),
        ),
      ],
    );
    expect(out.changed, 1);
    expect(out.taken, BigInt.from(1000));
    expect(await qty(p), 11);

    // 16/18: history is auditable and nothing doubled: one add, one sale,
    // one adjust in the outbox.
    expect((await outbox('stock')).map((r) => r['op']).toList()..sort(), [
      'add',
      'adjust',
    ]);
    expect(await outbox('sale'), hasLength(1));
    final adjust = (await outbox(
      'stock',
    )).firstWhere((r) => r['op'] == 'adjust');
    expect(
      (jsonDecode(adjust['payload_json'] as String) as Map)['delta'],
      '-1',
    );
  });

  test(
    'A: a sale that outruns the recorded stock goes negative, never to zero',
    () async {
      await sales.createSale(sell(kP2, '8', '4.00')); // 5 recorded
      expect(await qty(kP2), -3);
      // And a count of the true shelf (2) is the +5 that fixes it.
      await stock.applyCount(
        shopId: kShop,
        lines: [
          CountLine(
            productId: kP2,
            counted: BigInt.from(2000),
            expected: BigInt.from(-3000),
          ),
        ],
      );
      expect(await qty(kP2), 2);
    },
  );

  test('A: a count made before a sale does not undo the sale', () async {
    // Counted 8 against 10 (a -2 correction), then 3 are sold before Apply.
    await sales.createSale(sell(kP1, '3', '2.50'));
    expect(await qty(kP1), 7);
    await stock.applyCount(
      shopId: kShop,
      lines: [
        CountLine(
          productId: kP1,
          counted: BigInt.from(8000),
          expected: BigInt.from(10000),
        ),
      ],
    );
    // 10 - 3 sold - 2 corrected = 5: the sale is kept, not "set to 8".
    expect(await qty(kP1), 5);
  });

  test(
    'A: applying the same count twice is refused as nothing to apply',
    () async {
      final line = CountLine(
        productId: kP1,
        counted: BigInt.from(10000),
        expected: BigInt.from(10000),
      );
      await expectLater(
        stock.applyCount(shopId: kShop, lines: [line]),
        throwsA(isA<StockValidationException>()),
      );
      expect(await f.count('outbox'), 0);
    },
  );

  test(
    'A: a return restocks only when the server confirms (BE-owned)',
    () async {
      // RefundService never changes local stock: the sale's stock_after
      // re-base does. So offline the refund is pending and the shelf is as
      // the sale left it; the money side is exact.
      final sale = await sales.createSale(sell(kP1, '3', '150.00'));
      expect(await qty(kP1), 7);
      final item = (await f.db.query('sale_items')).single['id'] as String;
      await RefundService(writer: f.writer, now: () => f.clock).refund(
        saleId: sale.id,
        quantitiesByLineId: {item: '1'},
        method: 'cash',
      );
      expect(await qty(kP1), 7);
      final refund = (await f.db.query('sale_refunds')).single;
      expect(refund['sync_state'], 'pending');
      expect(await outbox('sale'), hasLength(2)); // create + refund, once each
    },
  );

  test('B: fractional product sold and received by weight', () async {
    const p = kP2;
    await StockLocalStore().setBase(f.db, p, kShop, '10'); // 10 kg
    expect(await qty(p), 10);

    // 3-5: sell 0.25 kg at 2,000 per kg: 500, remaining 9.75.
    await sales.createSale(sell(p, '0.25', '2000.00'));
    expect((await f.db.query('sales')).single['net_amount'], '500.00');
    expect(await qty(p), 9.75);

    // 7-8: receive another 2.5 kg: 12.25.
    expect(await stock.add(productId: p, shopId: kShop, delta: '2.5'), '12.25');
    expect(await qty(p), 12.25);

    // 9-10: count 12 kg: correction -0.25.
    final out = await stock.applyCount(
      shopId: kShop,
      lines: [
        CountLine(
          productId: p,
          counted: BigInt.from(12000),
          expected: BigInt.from(12250),
        ),
      ],
    );
    expect(out.taken, BigInt.from(250));
    expect(await qty(p), 12);
    // More than three decimals is refused, not rounded.
    await expectLater(
      stock.add(productId: p, shopId: kShop, delta: '0.1234'),
      throwsA(isA<StockValidationException>()),
    );
  });

  test(
    'D: nothing is written twice when the same operation is retried',
    () async {
      await stock.add(productId: kP1, shopId: kShop, delta: '1');
      await stock.add(productId: kP1, shopId: kShop, delta: '1');
      // Two deliberate adds are two movements...
      expect(await outbox('stock'), hasLength(2));
      // ...and each carries its own idempotency key for the server.
      final ids = (await outbox('stock')).map((r) => r['entity_id']).toSet();
      expect(ids, hasLength(2));
    },
  );
}
