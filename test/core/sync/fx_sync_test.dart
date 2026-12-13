// Foreign-currency pricing through the real engine, appliers and services:
// the confirm result paths (applied / superseded / rejected / duplicate),
// accepting no-origin server rows, linked product writes, and the opt-in
// entity catch-up.
import 'package:amana_pos/core/fx/fx_inputs.dart';
import 'package:amana_pos/core/fx/fx_pricing.dart';
import 'package:amana_pos/core/sync/contract/sync_contract.dart';
import 'package:amana_pos/core/sync/outbox/outbox_entry.dart';
import 'package:amana_pos/core/sync/sync_engine.dart';
import 'package:amana_pos/features/products/data/model/request/update_product_request_dto.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fx_device.dart';

PushResult _fxResult(
  OutboxEntry m, {
  required String status,
  String? reason,
  String? currentRate,
  String? currentEvent,
  PushStatus pushStatus = PushStatus.applied,
}) => PushResult(
  mutationId: m.mutationId,
  status: pushStatus,
  entityId: m.entityId,
  extra: {
    'fx_status': status,
    'fx_reason': reason,
    'current_rate': currentRate,
    'current_rate_event_id': currentEvent,
    'products_repriced': 0,
  },
);

void main() {
  late FxDevice d;
  setUp(() async => d = await FxDevice.create());
  tearDown(() => d.dispose());

  /// Seeds the catalog at 6000 and confirms 6600 (p5 left out) offline.
  Future<String> confirmed() async {
    await d.seedCatalog(rate: '6000', rateEventId: 'old-ev');
    final r = await d.fx.confirmRate(
      Decimal.parse('6600'),
      exclusions: const FxExclusions(productIds: {'p5'}),
    );
    return r.eventId;
  }

  group('superseded', () {
    test(
      'the catalog ends on current_rate (no exclusions), notice written',
      () async {
        final id = await confirmed();
        d.transport.onPush = (m) => _fxResult(
          m,
          status: 'superseded',
          currentRate: '6800',
          currentEvent: 'ev-new',
        );
        expect(await d.sync(), SyncOutcome.completed);

        expect(await d.priceOf('p1'), '748000.00');
        expect((await d.productJson('p1'))['cost_price'], '680000.00');
        expect(await d.priceOf('p2'), '7038000.00');
        // p5 was excluded from OUR event, not from the server's rate.
        expect(await d.priceOf('p5'), '78000.00');
        expect(await d.priceOf('p3'), '50.00');
        expect(await d.priceOf('p4'), '1.00');
        expect((await d.productJson('p1'))['fx_rate_event_id'], 'ev-new');
        final biz = await d.businessJson();
        expect(biz['fx_rate'], '6800');
        expect(biz['fx_rate_event_id'], 'ev-new');
        expect(biz['fx_enabled'], true);
        expect((await d.entityJson('fx_rate', id))!['status'], 'superseded');
        final notice = (await d.fx.rateNotice())!;
        expect(notice.superseded, isTrue);
        expect(notice.rate, Decimal.parse('6800'));
        await d.fx.dismissRateNotice();
        expect(await d.fx.rateNotice(), isNull);
        // Versions never moved.
        expect(await d.productColumn('p1', 'version'), 1);
      },
    );

    test('no current rate: prices kept, FX off locally', () async {
      await confirmed();
      d.transport.onPush = (m) => _fxResult(m, status: 'superseded');
      expect(await d.sync(), SyncOutcome.completed);
      expect(await d.priceOf('p1'), '726000.00');
      expect(await d.priceOf('p2'), '6831000.00');
      final biz = await d.businessJson();
      expect(biz['fx_enabled'], false);
      expect(biz['fx_rate'], isNull);
      expect(biz['fx_rate_event_id'], isNull);
    });
  });

  group('rejected', () {
    for (final reason in [
      'FX_NOT_ENABLED',
      'forbidden',
      'currency_changed',
      'FX_RATE_INVALID',
    ]) {
      test('$reason re-applies current_rate straight away', () async {
        final id = await confirmed();
        d.transport.onPush = (m) => _fxResult(
          m,
          status: 'rejected',
          reason: reason,
          currentRate: '6800',
          currentEvent: 'ev-cur',
        );
        expect(await d.sync(), SyncOutcome.completed);
        expect(await d.priceOf('p1'), '748000.00');
        expect(await d.priceOf('p2'), '7038000.00');
        expect(await d.priceOf('p5'), '78000.00');
        final biz = await d.businessJson();
        expect(biz['fx_rate'], '6800');
        expect(biz['fx_rate_event_id'], 'ev-cur');
        final ev = (await d.entityJson('fx_rate', id))!;
        expect(ev['status'], 'rejected');
        expect(ev['reason'], reason);
        final notice = (await d.fx.rateNotice())!;
        expect(notice.superseded, isFalse);
        expect(notice.reason, reason);
      });
    }

    test('a duplicate result changes nothing', () async {
      final id = await confirmed();
      d.transport.onPush = (m) => _fxResult(
        m,
        status: 'superseded',
        currentRate: '6800',
        currentEvent: 'ev-new',
        pushStatus: PushStatus.duplicate,
      );
      expect(await d.sync(), SyncOutcome.completed);
      expect(await d.priceOf('p1'), '726000.00');
      expect((await d.businessJson())['fx_rate'], '6600');
      expect((await d.entityJson('fx_rate', id))!['status'], 'pending');
      expect(await d.fx.rateNotice(), isNull);
    });
  });

  group('rows without an origin right after our own push', () {
    Map<String, dynamic> row(String id, String price, String cost) => {
      'id': id,
      'name': id,
      'category': 'phones',
      'price': price,
      'cost_price': cost,
      'unit': 'piece',
      'is_active': true,
      'fx_linked': true,
      'cost_foreign': '100',
    };

    test('higher versions are applied, version <= local is dropped', () async {
      final id = await confirmed();
      d.transport.onPush = (m) => _fxResult(
        m,
        status: 'applied',
        currentRate: '6600',
        currentEvent: id,
      );
      d.transport.pullPages.add([
        PullChange(
          seq: 1,
          entity: 'product',
          op: 'upsert',
          id: 'p1',
          version: 2,
          data: row('p1', '700000.00', '650000.00'),
        ),
        // Same version as local: must NOT roll the row back / over.
        PullChange(
          seq: 2,
          entity: 'product',
          op: 'upsert',
          id: 'p2',
          version: 1,
          data: row('p2', '9.00', '9.00'),
        ),
        PullChange(
          seq: 3,
          entity: 'business',
          op: 'upsert',
          id: fxBizId,
          version: 4,
          data: {
            'id': fxBizId,
            'name': 'Shop',
            'fx_enabled': true,
            'fx_currency': 'USD',
            'fx_rate': '6600',
            'fx_rate_event_id': 'srv-ev',
            'fx_rate_confirmed_at': '2026-12-11T10:05:00Z',
          },
        ),
      ]);
      expect(await d.sync(), SyncOutcome.completed);

      expect(await d.priceOf('p1'), '700000.00');
      expect(await d.productColumn('p1', 'version'), 2);
      expect(await d.productColumn('p1', 'price'), '700000.00');
      expect(await d.priceOf('p2'), '6831000.00');
      expect(await d.productColumn('p2', 'version'), 1);
      final biz = await d.businessJson();
      expect(biz['fx_rate_event_id'], 'srv-ev');
      expect((await d.entityJson('fx_rate', id))!['status'], 'applied');
      expect(await d.fx.rateNotice(), isNull);
    });
  });

  group('linked product write', () {
    test(
      'payload has fx fields and no price; local price is computed',
      () async {
        await d.seedCatalog(rate: '6000', rateEventId: 'ev0');
        // p3 is not linked: link it.
        await d.products.update(
          'p3',
          UpdateProductRequestDto(),
          fx: const FxProductInput(
            linked: true,
            costForeign: '50',
            marginPct: '10',
          ),
        );
        // 50 * 1.10 * 6000 = 330000, cost 300000.
        expect(await d.priceOf('p3'), '330000.00');
        expect((await d.productJson('p3'))['cost_price'], '300000.00');
        expect(await d.productColumn('p3', 'price'), '330000.00');
        final m = (await d.outboxRows()).single;
        expect(m.entity, 'product');
        expect(m.op, 'update');
        expect(m.payload['fx_linked'], true);
        expect(m.payload['cost_foreign'], '50');
        expect(m.payload['fx_margin_pct'], '10');
        expect(m.payload.containsKey('price'), isFalse);
        expect(m.payload.containsKey('cost_price'), isFalse);
        expect(m.baseVersion, 1);
      },
    );

    test('a manual price typed for a linked product is not sent', () async {
      await d.seedCatalog(rate: '6000', rateEventId: 'ev0');
      await d.products.update(
        'p2',
        UpdateProductRequestDto(name: 'Phone', price: '1.00'),
        fx: const FxProductInput(
          linked: true,
          costForeign: '950',
          marginPct: '20',
        ),
      );
      final m = (await d.outboxRows()).single;
      expect(m.payload.containsKey('price'), isFalse);
      expect(m.payload['cost_foreign'], '950');
      // 950 * 1.2 * 6000 = 6,840,000.
      expect(await d.priceOf('p2'), '6840000.00');
    });

    test('merged + server_state is applied to the local row', () async {
      await d.seedCatalog(rate: '6000', rateEventId: 'ev0');
      await d.products.update(
        'p3',
        UpdateProductRequestDto(),
        fx: const FxProductInput(
          linked: true,
          costForeign: '50',
          marginPct: '10',
        ),
      );
      d.transport.onPush = (m) => PushResult(
        mutationId: m.mutationId,
        status: PushStatus.applied,
        entityId: m.entityId,
        version: 2,
        merged: true,
        serverState: {
          'id': 'p3',
          'version': 2,
          'name': 'p3',
          'category': 'misc',
          'price': '331000.00',
          'cost_price': '300000.00',
          'unit': 'piece',
          'is_active': true,
          'fx_linked': true,
          'cost_foreign': '50.0000',
          'fx_margin_pct': '10.000',
          'fx_rate_event_id': 'srv-ev',
        },
      );
      expect(await d.sync(), SyncOutcome.completed);
      expect(await d.priceOf('p3'), '331000.00');
      expect(await d.productColumn('p3', 'price'), '331000.00');
      expect((await d.productJson('p3'))['fx_rate_event_id'], 'srv-ev');
      expect(await d.productColumn('p3', 'version'), 2);
    });
  });

  group('opt-in entities', () {
    final usd = {
      'id': 'c-usd',
      'code': 'USD',
      'name_en': 'US Dollar',
      'name_ar': 'دولار أمريكي',
      'symbol': r'$',
      'decimals': 2,
      'default_rounding_step': '100',
      'default_rounding_mode': 'up',
      'can_be_pricing': true,
      'can_be_local': false,
      'is_active': true,
    };
    final rate = {
      'id': 'e1',
      'pricing_currency': 'USD',
      'local_currency': 'SDG',
      'rate': '6000',
      'confirmed_at': '2026-12-10T08:00:00Z',
      'effective_at': '2026-12-10T08:00:00Z',
      'status': 'applied',
      'products_repriced': 12,
    };

    test('fetched once with the capability; pull names fx_rate', () async {
      await d.seedBusiness();
      d.transport.bootstrapItems['currency'] = [usd];
      d.transport.bootstrapItems['fx_rate'] = [rate];
      expect(await d.sync(), SyncOutcome.completed);
      expect(d.transport.bootstrapAsked, ['currency', 'fx_rate']);
      final currencies = await d.fx.currencies();
      expect(currencies.single.code, 'USD');
      expect(currencies.single.canBePricing, isTrue);
      final history = await d.fx.history();
      expect(history.single.id, 'e1');
      expect(history.single.productsRepriced, 12);

      final entities = d.transport.pullEntities.single!;
      expect(entities, contains('fx_rate'));
      expect(entities, contains('product'));
      expect(entities, contains('business'));
      expect(entities, isNot(contains('currency')));
      // Once only.
      expect(await d.sync(), SyncOutcome.completed);
      expect(d.transport.bootstrapAsked, ['currency', 'fx_rate']);
    });

    test('a 400 for fx_rate (cashier) is tolerated and not retried', () async {
      await d.seedBusiness();
      d.transport.bootstrapItems['currency'] = [usd];
      d.transport.bootstrap400.add('fx_rate');
      expect(await d.sync(), SyncOutcome.completed);
      expect((await d.fx.currencies()).single.code, 'USD');
      expect(await d.fx.history(), isEmpty);
      expect(await d.sync(), SyncOutcome.completed);
      expect(d.transport.bootstrapAsked, ['currency', 'fx_rate']);
    });

    test('without the capability: no catch-up, pull has no entities', () async {
      await d.seedBusiness();
      d.transport.capabilities = {};
      expect(await d.sync(), SyncOutcome.completed);
      expect(d.transport.bootstrapAsked, isEmpty);
      expect(d.transport.pullEntities.single, isNull);
    });
  });
}
