import 'package:amana_pos/core/fx/fx_inputs.dart';
import 'package:amana_pos/core/fx/fx_models.dart';
import 'package:amana_pos/core/fx/fx_pricing.dart';
import 'package:amana_pos/core/permissions/app_permissions.dart';
import 'package:amana_pos/core/sync/outbox/outbox_entry.dart';
import 'package:amana_pos/core/sync/contract/sync_contract.dart';
import 'package:amana_pos/features/category/data/models/requests/edit_category_request_dto.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../sync/support/fx_device.dart';

FxSettingsInput _settings({
  bool enabled = true,
  String margin = '15',
  String step = '1000',
  String mode = 'nearest',
}) => FxSettingsInput(
  enabled: enabled,
  currency: 'USD',
  defaultMarginPct: margin,
  roundingStep: step,
  roundingMode: mode,
);

void main() {
  late FxDevice d;
  tearDown(() => d.dispose());

  group('confirmRate', () {
    test(
      'applies locally in one write: one outbox entry, no product mutations',
      () async {
        d = await FxDevice.create();
        await d.seedCatalog(rate: '6000', rateEventId: 'old-ev');

        final r = await d.fx.confirmRate(
          Decimal.parse('6600'),
          exclusions: const FxExclusions(productIds: {'p5'}),
        );

        // Only the eligible products changed, to the vector-correct values.
        expect(await d.priceOf('p1'), '726000.00');
        expect((await d.productJson('p1'))['cost_price'], '660000.00');
        expect(await d.priceOf('p2'), '6831000.00');
        expect((await d.productJson('p2'))['cost_price'], '5940000.00');
        expect(await d.priceOf('p3'), '50.00'); // not linked
        expect(await d.priceOf('p4'), '1.00'); // category never follows
        expect(await d.priceOf('p5'), '1.00'); // excluded this time
        expect(r.repriced, 2);
        expect((await d.productJson('p1'))['fx_rate_event_id'], r.eventId);
        expect(
          (await d.productJson('p3')).containsKey('fx_rate_event_id'),
          isFalse,
        );
        // Local versions are untouched.
        for (final id in ['p1', 'p2', 'p3', 'p4', 'p5']) {
          expect(await d.productColumn(id, 'version'), 1, reason: id);
        }
        expect(await d.productColumn('p1', 'price'), '726000.00');

        // Business row: rate, event id, confirmed time; version kept.
        final biz = await d.businessJson();
        expect(biz['fx_rate'], '6600');
        expect(biz['fx_rate_event_id'], r.eventId);
        expect(biz['fx_rate_confirmed_at'], d.clock.toIso8601String());
        final bv = (await d.db.query(
          'synced_entities',
          where: 'entity = ?',
          whereArgs: ['business'],
        )).single['version'];
        expect(bv, 3);

        // The event row.
        final ev = (await d.entityJson('fx_rate', r.eventId))!;
        expect(ev['status'], 'pending');
        expect(ev['rate'], '6600');
        expect(ev['excluded_product_ids'], ['p5']);
        expect(ev['local'], true);

        // Exactly one outbox row, no product / category mutation.
        final rows = await d.outboxRows();
        expect(rows, hasLength(1));
        final m = rows.single;
        expect(m.entity, 'fx_rate');
        expect(m.op, 'confirm');
        expect(m.entityId, r.eventId);
        expect(m.payload['rate'], '6600');
        expect(m.payload['pricing_currency'], 'USD');
        expect(m.payload['confirmed_at'], d.clock.toIso8601String());
        expect(m.payload['excluded_product_ids'], ['p5']);
        expect(m.payload['excluded_category_ids'], isEmpty);
        expect(rows.where((e) => e.entity == 'product'), isEmpty);
      },
    );

    test('a rate above 9,999,999,999.99 throws and writes nothing', () async {
      d = await FxDevice.create();
      await d.seedCatalog(rate: '6000', rateEventId: 'old-ev');
      await expectLater(
        d.fx.confirmRate(Decimal.parse('99999999999')),
        throwsA(isA<FxRateInvalidException>()),
      );
      expect(await d.outboxRows(), isEmpty);
      expect(await d.priceOf('p2'), '1.00');
      expect((await d.businessJson())['fx_rate'], '6000');
      expect(await d.entityJson('fx_rate', 'x'), isNull);
      expect(
        await d.db.query('synced_entities', where: "entity = 'fx_rate'"),
        isEmpty,
      );
    });

    test('a cashier cannot confirm', () async {
      d = await FxDevice.create(role: AppUserRole.cashier);
      await d.seedCatalog(rate: '6000');
      await expectLater(
        d.fx.confirmRate(Decimal.parse('6600')),
        throwsA(isA<Exception>()),
      );
      expect(await d.outboxRows(), isEmpty);
    });
  });

  group('daily prompt', () {
    Future<void> setUpBiz({
      bool enabled = true,
      String? confirmedAt = '2026-12-10T08:00:00Z',
    }) => d.seedBusiness(
      enabled: enabled,
      rate: '6000',
      rateEventId: 'ev0',
      rateConfirmedAt: confirmedAt,
    );

    test('shown to owner and manager, never to a cashier', () async {
      for (final (role, shown) in [
        (AppUserRole.owner, true),
        (AppUserRole.manager, true),
        (AppUserRole.cashier, false),
      ]) {
        d = await FxDevice.create(role: role);
        await setUpBiz();
        expect((await d.fx.promptInfo()).show, shown, reason: '$role');
        await d.dispose();
      }
      d = await FxDevice.create();
    });

    test('not shown when fx is off', () async {
      d = await FxDevice.create();
      await setUpBiz(enabled: false);
      expect((await d.fx.promptInfo()).show, isFalse);
    });

    test(
      'a rate with an effective time today (business zone) hides it',
      () async {
        d = await FxDevice.create();
        // 22:30 UTC on the 10th is 00:30 on the 11th in Khartoum (UTC+2).
        await setUpBiz(confirmedAt: '2026-12-10T22:30:00Z');
        expect((await d.fx.promptInfo()).show, isFalse);
      },
    );

    test('an applied event today hides it; a rejected one does not', () async {
      d = await FxDevice.create();
      await setUpBiz();
      Future<void> event(String id, String status) =>
          d.db.insert('synced_entities', {
            'entity': 'fx_rate',
            'id': id,
            'version': null,
            'json':
                '{"id":"$id","rate":"6100","pricing_currency":"USD",'
                '"confirmed_at":"2026-12-11T06:00:00Z",'
                '"effective_at":"2026-12-11T06:00:00Z","status":"$status"}',
            'updated_at': '2026-12-11T06:00:00Z',
          });
      await event('e1', 'rejected');
      expect((await d.fx.promptInfo()).show, isTrue);
      await event('e2', 'applied');
      expect((await d.fx.promptInfo()).show, isFalse);
    });

    test('Not now hides it for the day, it returns the next day', () async {
      d = await FxDevice.create();
      await setUpBiz();
      expect((await d.fx.promptInfo()).show, isTrue);
      await d.fx.notNow();
      expect((await d.fx.promptInfo()).show, isFalse);
      d.clock = d.clock.add(const Duration(days: 1));
      expect((await d.fx.promptInfo()).show, isTrue);
    });
  });

  group('settings', () {
    test(
      'sends only changed fx keys, reprices on margin change, not on off/on',
      () async {
        d = await FxDevice.create();
        await d.seedCatalog(rate: '6000', rateEventId: 'ev0');

        await d.fx.saveSettings(_settings(margin: '25'));
        var rows = await d.outboxRows();
        expect(rows, hasLength(1));
        expect(rows.single.entity, 'business');
        expect(rows.single.op, 'update');
        expect(rows.single.entityId, fxBizId);
        expect(rows.single.baseVersion, 3);
        expect(rows.single.payload, {'fx_default_margin_pct': '25'});
        // p5 uses the default margin: 10 * 1.25 * 6000 = 75000.
        expect(await d.priceOf('p5'), '75000.00');
        expect(await d.priceOf('p1'), '660000.00'); // category margin 10
        expect(await d.priceOf('p3'), '50.00');
        expect((await d.businessJson())['fx_default_margin_pct'], '25');

        // Off: prices stay, payload is just the switch.
        await d.db.update(
          'products',
          {'price': '5.00'},
          where: 'id = ?',
          whereArgs: ['p5'],
        );
        await d.fx.saveSettings(_settings(enabled: false, margin: '25'));
        rows = await d.outboxRows();
        expect(rows.last.payload, {'fx_enabled': false});
        expect(await d.productColumn('p5', 'price'), '5.00');
        expect((await d.businessJson())['fx_enabled'], false);

        // Back on: nothing is repriced until the next confirmed rate.
        await d.fx.saveSettings(_settings(margin: '25'));
        expect((await d.outboxRows()).last.payload, {'fx_enabled': true});
        expect(await d.productColumn('p5', 'price'), '5.00');
      },
    );

    test('an unchanged save writes nothing; a non-owner is refused', () async {
      d = await FxDevice.create();
      await d.seedCatalog(rate: '6000');
      await d.fx.saveSettings(_settings());
      expect(await d.outboxRows(), isEmpty);
      d.role = AppUserRole.manager;
      await expectLater(
        d.fx.saveSettings(_settings(margin: '30')),
        throwsA(isA<Exception>()),
      );
    });

    test('a refusal warning is stored and read once', () async {
      d = await FxDevice.create();
      await d.seedCatalog(rate: '6000');
      d.transport.onPush = (m) => PushResult(
        mutationId: m.mutationId,
        status: PushStatus.applied,
        entityId: m.entityId,
        warnings: const ['fx_settings_rejected:FX_CURRENCY_LOCKED'],
      );
      await d.fx.saveSettings(_settings(margin: '30'));
      expect(await d.sync(), isNotNull);
      expect((await d.outboxRows()).single.status, OutboxStatus.done);
      expect(await d.fx.takeSettingsNotice(), 'FX_CURRENCY_LOCKED');
      expect(await d.fx.takeSettingsNotice(), isNull);
    });
  });

  group('category', () {
    test(
      'a changed profit reprices that subtree locally, one category update',
      () async {
        d = await FxDevice.create();
        await d.seedCatalog(rate: '6000', rateEventId: 'ev0');
        await d.categories.update(
          'phones',
          EditCategoryRequestDto(),
          fx: const FxCategoryInput(marginPct: '30'),
        );
        // p1: 100 * 1.30 * 6000 = 780000.
        expect(await d.priceOf('p1'), '780000.00');
        expect((await d.productJson('p1'))['cost_price'], '600000.00');
        // Other categories untouched.
        expect(await d.priceOf('p2'), '1.00');
        expect(await d.priceOf('p5'), '1.00');
        final rows = await d.outboxRows();
        expect(rows, hasLength(1));
        expect(rows.single.entity, 'category');
        expect(rows.single.op, 'update');
        expect(rows.single.entityId, 'phones');
        expect(rows.single.payload, {'fx_margin_pct': '30'});
      },
    );
  });
}
