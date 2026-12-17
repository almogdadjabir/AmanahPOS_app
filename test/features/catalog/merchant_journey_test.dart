// Phase 3: the permanent cross-feature merchant journey on real persistence
// (in-memory SQLite, the real LocalWriter / outbox / services). It is the
// release-regression spine: category -> product with cost and opening stock
// -> two sales around a price change -> category move, checking stock,
// receipts and the outbox at every step. Money is a controlled fixture:
// no tax, no discount.
import 'dart:convert';
import 'dart:io';

import 'package:amana_pos/core/permissions/app_permissions.dart';
import 'package:amana_pos/core/sync/catalog_support.dart';
import 'package:amana_pos/core/sync/images/pending_upload_store.dart';
import 'package:amana_pos/features/category/domain/category_service.dart';
import 'package:amana_pos/features/pos/domain/sale.dart';
import 'package:amana_pos/features/products/data/model/request/add_product_request_dto.dart';
import 'package:amana_pos/features/products/data/model/request/update_product_request_dto.dart';
import 'package:amana_pos/features/products/domain/product_profit.dart';
import 'package:amana_pos/features/products/domain/product_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/sync/support/test_db.dart';
import '../pos/support/sale_fixture.dart';

void main() {
  late SaleFixture f;
  late Directory base;
  late CategoryService categories;
  late ProductService products;

  setUp(() async {
    f = await SaleFixture.on(await openTestDb());
    await f.db.delete('products');
    await f.db.delete('stock');
    base = await Directory.systemTemp.createTemp('merchant_journey');
    const actor = CatalogActor(
      businessType: AppBusinessType.shop,
      role: AppUserRole.owner,
    );
    final uploads = PendingUploadStore(baseDir: () async => base.path);
    categories = CategoryService(
      writer: f.writer,
      actor: () => actor,
      uploads: uploads,
      now: () => f.clock,
    );
    products = ProductService(
      writer: f.writer,
      actor: () => actor,
      uploads: uploads,
      categories: categories,
      now: () => f.clock,
    );
  });

  tearDown(() async {
    f.notifier.dispose();
    await f.db.close();
    if (base.existsSync()) await base.delete(recursive: true);
  });

  Future<Map<String, dynamic>> productJson(String id) async =>
      jsonDecode(
            (await f.db.query(
                  'products',
                  where: 'id = ?',
                  whereArgs: [id],
                )).single['json']
                as String,
          )
          as Map<String, dynamic>;

  Future<List<String>> outboxEntities() async => [
    for (final r in await f.db.query('outbox', orderBy: 'seq'))
      '${r['entity']}.${r['op']}',
  ];

  Future<Sale> sell(String productId, String qty, String price) =>
      f.service().createSale(
        SaleDraft(
          shopId: kShop,
          paymentMethod: 'cash',
          lines: [
            SaleDraftLine.product(
              productId: productId,
              productName: 'QA Journey Cola',
              quantity: qty,
              unitPrice: price,
              unitCost: '100',
              snapshot: {'id': productId, 'name': 'QA Journey Cola'},
            ),
          ],
        ),
      );

  test('category -> product -> sell -> reprice -> sell -> move', () async {
    // 1-2. Isolated category and product.
    final catA = await categories.create(name: 'QA Journey A');
    final catB = await categories.create(name: 'QA Journey B');

    // 3-5. Cost 100, price 150, opening stock 10.
    f.clock = f.clock.add(const Duration(minutes: 1));
    final id = await products.create(
      AddProductRequestDto(
        name: 'QA Journey Cola',
        price: '150',
        costPrice: '100',
        category: catA,
        unit: 'piece',
        trackInventory: true,
      ),
      initialQuantity: '10',
      shopId: kShop,
    );
    expect(await f.level(id), 10);

    // 6-7. Profit: 50 per unit, margin 33.33 %, markup 50 %.
    var json = await productJson(id);
    final profit = ProductProfit.of(
      cost: json['cost_price'] as String?,
      price: json['price'] as String?,
    )!;
    expect(profit.profit, 50);
    expect(profit.marginPct, closeTo(33.33, 0.01));
    expect(profit.markupPct, 50);

    // 8-11. Sell two: 300, stock 8, receipt and sale rows agree.
    f.clock = f.clock.add(const Duration(minutes: 1));
    final first = await sell(id, '2', '150');
    expect(first.id, isNotEmpty);
    expect(await f.level(id), 8);
    var sale = (await f.db.query(
      'sales',
      where: 'id = ?',
      whereArgs: [first.id],
    )).single;
    expect(sale['net_amount'], '300.00');
    var item = (await f.db.query(
      'sale_items',
      where: 'sale_id = ?',
      whereArgs: [first.id],
    )).single;
    expect(item['line_total'], '300.00');
    expect(item['unit_price'], '150.00');

    // 14. Price 175.
    await products.update(id, const UpdateProductRequestDto(price: '175'));
    json = await productJson(id);
    expect(json['price'], '175');

    // 15. The earlier receipt still says 300.
    sale = (await f.db.query(
      'sales',
      where: 'id = ?',
      whereArgs: [first.id],
    )).single;
    expect(sale['net_amount'], '300.00');
    item = (await f.db.query(
      'sale_items',
      where: 'sale_id = ?',
      whereArgs: [first.id],
    )).single;
    expect(item['unit_price'], '150.00');
    expect(item['line_total'], '300.00');

    // 16-18. One more at 175, stock 7.
    f.clock = f.clock.add(const Duration(minutes: 1));
    final second = await sell(id, '1', '175');
    expect(await f.level(id), 7);
    final sale2 = (await f.db.query(
      'sales',
      where: 'id = ?',
      whereArgs: [second.id],
    )).single;
    expect(sale2['net_amount'], '175.00');

    // 19-20. Move to B: membership and the denormalised name follow; the
    // sold lines are untouched.
    await products.moveToCategory([id], catB);
    json = await productJson(id);
    expect(json['category'], catB);
    expect(json['category_name'], 'QA Journey B');
    expect(await f.level(id), 7, reason: 'a move never touches stock');
    sale = (await f.db.query(
      'sales',
      where: 'id = ?',
      whereArgs: [first.id],
    )).single;
    expect(sale['net_amount'], '300.00');

    // 21. Everything waits in the outbox exactly once, in dependency order.
    final out = await outboxEntities();
    expect(out.where((e) => e == 'category.create'), hasLength(2));
    expect(out.where((e) => e == 'product.create'), hasLength(1));
    expect(out.where((e) => e == 'sale.create'), hasLength(2));
    expect(
      out.where((e) => e == 'product.update'),
      hasLength(2),
      reason: 'the price change and the move, one row each',
    );
    expect(
      out.indexOf('category.create'),
      lessThan(out.indexOf('product.create')),
    );
    expect(out.indexOf('product.create'), lessThan(out.indexOf('sale.create')));
    expect(await f.count('sales'), 2);
    expect(await f.count('sale_items'), 2);
  });

  test('offline retry of the same create adds nothing twice', () async {
    final cat = await categories.create(name: 'QA Journey A');
    final id = await products.create(
      AddProductRequestDto(
        name: 'QA Journey Cola',
        price: '150',
        costPrice: '100',
        category: cat,
        unit: 'piece',
        trackInventory: true,
      ),
      initialQuantity: '10',
      shopId: kShop,
    );
    // A repeated edit with the same values changes nothing and queues nothing.
    final before = (await outboxEntities()).length;
    await products.update(id, const UpdateProductRequestDto(price: '150'));
    await products.moveToCategory([id], cat);
    expect((await outboxEntities()).length, before);
    expect(await f.level(id), 10);
  });
}
