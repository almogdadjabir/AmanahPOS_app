import 'dart:convert';
import 'dart:io';

import 'package:amana_pos/core/fx/fx_inputs.dart';
import 'package:amana_pos/core/permissions/app_permissions.dart';
import 'package:amana_pos/core/sync/catalog_support.dart';
import 'package:amana_pos/core/sync/images/pending_upload_store.dart';
import 'package:amana_pos/features/category/data/models/requests/edit_category_request_dto.dart';
import 'package:amana_pos/features/category/domain/category_service.dart';
import 'package:amana_pos/features/products/data/model/request/add_product_request_dto.dart';
import 'package:amana_pos/features/products/data/model/request/update_product_request_dto.dart';
import 'package:amana_pos/features/products/domain/product_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../core/sync/support/test_db.dart';
import '../../pos/support/sale_fixture.dart';

const _cat = 'c0000000-0000-4000-8000-000000000001';
const _biz = 'b0000000-0000-4000-8000-000000000001';

void main() {
  late SaleFixture f;
  late Directory base;
  late ProductService products;
  late CategoryService categories;

  Future<void> business({String? rate = '6600', bool enabled = true}) =>
      f.db.insert('synced_entities', {
        'entity': 'business',
        'id': _biz,
        'version': 5,
        'json': jsonEncode({
          'id': _biz,
          'name': 'Shop',
          'currency': 'SDG',
          'fx_enabled': enabled,
          'fx_currency': 'USD',
          'fx_default_margin_pct': '12',
          'fx_rounding_step': '1000',
          'fx_rounding_mode': 'nearest',
          'fx_rate': rate,
          'fx_rate_event_id': rate == null ? null : 'ev1',
          'fx_local_decimals': 2,
        }),
      });

  setUp(() async {
    f = await SaleFixture.on(await openTestDb());
    base = await Directory.systemTemp.createTemp('fx_forms');
    const actor = CatalogActor(
      businessType: AppBusinessType.shop,
      role: AppUserRole.owner,
    );
    categories = CategoryService(
      writer: f.writer,
      actor: () => actor,
      now: () => f.clock,
    );
    products = ProductService(
      writer: f.writer,
      actor: () => actor,
      uploads: PendingUploadStore(baseDir: () async => base.path),
      categories: categories,
      now: () => f.clock,
    );
    await f.db.insert('categories', {
      'id': _cat,
      'tenant_id': 't1',
      'name': 'Phones',
      'version': 2,
      'json': jsonEncode({
        'id': _cat,
        'name': 'Phones',
        'is_active': true,
        'product_count': 0,
        'fx_margin_pct': '10',
      }),
    });
  });

  tearDown(() async {
    f.notifier.dispose();
    await f.db.close();
    if (base.existsSync()) await base.delete(recursive: true);
  });

  AddProductRequestDto dto() => const AddProductRequestDto(
    name: 'iPhone',
    price: '0',
    category: _cat,
    unit: 'piece',
    trackInventory: false,
  );

  Future<Map<String, dynamic>> json(String id) async =>
      jsonDecode(
            (await f.db.query(
                  'products',
                  where: 'id = ?',
                  whereArgs: [id],
                )).single['json']
                as String,
          )
          as Map<String, dynamic>;

  Future<List<Map<String, dynamic>>> payloads() async => [
    for (final r in await f.db.query('outbox', orderBy: 'seq'))
      jsonDecode(r['payload_json'] as String) as Map<String, dynamic>,
  ];

  test(
    'create linked: price computed here, sent without a price rule',
    () async {
      await business();
      final id = await products.create(
        dto(),
        fx: const FxProductInput(
          linked: true,
          costForeign: '900',
          marginPct: '15',
        ),
      );
      final j = await json(id);
      expect(j['price'], '6831000.00');
      expect(j['cost_price'], '5940000.00');
      expect(j['fx_linked'], isTrue);
      expect(j['cost_foreign'], '900');
      expect(j['fx_rate_event_id'], 'ev1');
      final p = (await payloads()).last;
      expect(p['fx_linked'], isTrue);
      expect(p['cost_foreign'], '900');
      expect(p['fx_margin_pct'], '15');
    },
  );

  test('create linked with no rate is refused', () async {
    await business(rate: null);
    expect(
      () => products.create(
        dto(),
        fx: const FxProductInput(linked: true, costForeign: '900'),
      ),
      throwsA(isA<CatalogValidationException>()),
    );
  });

  test(
    'update linked: the payload carries the dollar fields, no price',
    () async {
      await business();
      final id = await products.create(
        dto(),
        fx: const FxProductInput(
          linked: true,
          costForeign: '900',
          marginPct: '15',
        ),
      );
      await f.db.update('outbox', {'status': 'done'});
      await products.update(
        id,
        const UpdateProductRequestDto(price: '1'),
        fx: const FxProductInput(
          linked: true,
          costForeign: '1000',
          marginPct: '15',
        ),
      );
      final j = await json(id);
      expect(j['price'], '7590000.00');
      final p = (await payloads()).last;
      expect(p['cost_foreign'], '1000');
      expect(p.containsKey('price'), isFalse);
      expect(p.containsKey('cost_price'), isFalse);
    },
  );

  test('inherited profit comes from the category', () async {
    await business();
    final id = await products.create(
      dto(),
      fx: const FxProductInput(linked: true, costForeign: '180'),
    );
    // 180 * 1.10 * 6600 = 1,306,800 -> nearest 1000
    expect((await json(id))['price'], '1307000.00');
  });

  test('category profit change reprices its products locally', () async {
    await business();
    final id = await products.create(
      dto(),
      fx: const FxProductInput(linked: true, costForeign: '180'),
    );
    await categories.update(
      _cat,
      EditCategoryRequestDto(),
      fx: const FxCategoryInput(marginPct: '20'),
    );
    // 180 * 1.20 * 6600 = 1,425,600 -> 1,426,000
    expect((await json(id))['price'], '1426000.00');
    final p = (await payloads()).last;
    expect(p['fx_margin_pct'], '20');
  });

  test('bad inputs are refused', () async {
    await business();
    expect(
      () => products.create(
        dto(),
        fx: const FxProductInput(linked: true, costForeign: '1.23456'),
      ),
      throwsA(isA<CatalogValidationException>()),
    );
    expect(
      () => products.create(
        dto(),
        fx: const FxProductInput(
          linked: true,
          costForeign: '9',
          marginPct: '1001',
        ),
      ),
      throwsA(isA<CatalogValidationException>()),
    );
  });
}
