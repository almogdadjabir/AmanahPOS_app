import 'dart:convert';

import 'package:amana_pos/core/sync/appliers/sale_applier.dart';
import 'package:amana_pos/core/sync/contract/sync_contract.dart';
import 'package:amana_pos/features/returns/domain/refund_policy.dart';
import 'package:amana_pos/features/returns/domain/refund_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/sync/sale_applier_test.dart' show feedSale;
import '../../core/sync/support/test_db.dart';
import '../pos/support/sale_fixture.dart';

const _sale = '55555555-5555-4555-8555-555555555555';
const _item = '66666666-6666-4666-8666-666666666666';

/// Refund destinations: credit and split sales must never silently become
/// cash (Phase 6 finding 1). Sale is 3 x 2.50 = 7.50.
void main() {
  late SaleFixture f;
  late RefundService svc;

  setUp(() async {
    f = await SaleFixture.on(await openTestDb());
    svc = RefundService(writer: f.writer, now: () => f.clock);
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
  });
  tearDown(() async {
    f.notifier.dispose();
    await f.db.close();
  });

  Future<void> setPay(String method, Map<String, String> parts) async {
    await f.db.update('sales', {'payment_method': method});
    await f.db.delete('sale_payments');
    var i = 0;
    for (final e in parts.entries) {
      await f.db.insert('sale_payments', {
        'sale_id': _sale,
        'position': i++,
        'method': e.key,
        'amount': e.value,
      });
    }
  }

  Future<void> expectRefused(String method, String code, {String q = '1'}) =>
      expectLater(
        svc.refund(
          saleId: _sale,
          quantitiesByLineId: {_item: q},
          method: method,
        ),
        throwsA(
          isA<RefundValidationException>().having(
            (e) => e.message,
            'message',
            code,
          ),
        ),
      );

  test('on-account sale is refused, nothing written', () async {
    await setPay('credit', {'credit': '7.50'});
    await expectRefused('cash', 'refund_blocked_onAccount');
    expect(await f.db.query('sale_refunds'), isEmpty);
    expect(await f.db.query('outbox'), isEmpty);
  });

  test('split with a credit part is refused', () async {
    await setPay('split', {'cash': '3.00', 'bankak': '2.00', 'credit': '2.50'});
    await expectRefused('cash', 'refund_blocked_onAccount');
  });

  test('single-method sale only accepts its own method', () async {
    await setPay('bankak', {'bankak': '7.50'});
    await expectRefused('cash', 'refund_method_not_allowed_for_sale');
    await svc.refund(
      saleId: _sale,
      quantitiesByLineId: {_item: '1'},
      method: 'bankak',
    );
    expect((await f.db.query('sale_refunds')).single['method'], 'bankak');
  });

  test(
    'split sale: method must be one of its parts and is persisted',
    () async {
      await setPay('split', {'cash': '5.00', 'bankak': '2.50'});
      await expectRefused('card', 'refund_method_not_allowed_for_sale');
      await svc.refund(
        saleId: _sale,
        quantitiesByLineId: {_item: '1'},
        method: 'bankak',
      );
      final o = (await f.db.query('outbox')).single;
      expect(jsonDecode(o['payload_json'] as String)['method'], 'bankak');
    },
  );

  test('split sale: a method part cannot be refunded twice over', () async {
    await setPay('split', {'cash': '5.00', 'bankak': '2.50'});
    await svc.refund(
      saleId: _sale,
      quantitiesByLineId: {_item: '1'},
      method: 'bankak',
    );
    // Bankak part (2.50) is used up; one more unit through it is refused.
    await expectRefused('bankak', 'refund_exceeds_method_part');
    // Cash part still has room.
    await svc.refund(
      saleId: _sale,
      quantitiesByLineId: {_item: '1'},
      method: 'cash',
    );
    expect(await f.db.query('sale_refunds'), hasLength(2));
  });

  test('split sale without persisted parts is refused', () async {
    await setPay('split', {});
    await expectRefused('cash', 'refund_blocked_allocationsUnavailable');
  });

  test('policy: unknown method such as loyalty points is blocked', () {
    final p = RefundPolicy.plan(
      paymentMethod: 'loyalty_points',
      parts: const {},
      refundedCents: const {},
    );
    expect(p.block, RefundBlock.unsupportedMethod);
  });
}
