import 'package:amana_pos/features/pos/domain/sale_service.dart';
import 'package:amana_pos/features/sales_history/data/local/local_sales_history.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../core/sync/support/test_db.dart';
import '../../pos/support/sale_fixture.dart';

const _ali = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
const _sara = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';

/// Phase 6 findings 2 and 3: the sales search finds customers by name and
/// phone, and a customer's sales carry the customer's name (not Walk-in).
void main() {
  late SaleFixture f;
  late LocalSalesHistory history;

  Future<String> sell(String? customer) async {
    f.clock = f.clock.add(const Duration(minutes: 1));
    final s = await f.service().createSale(
      SaleDraft(
        shopId: kShop,
        paymentMethod: 'cash',
        customerId: customer,
        lines: const [
          SaleDraftLine.product(
            productId: kP1,
            productName: 'Tea',
            quantity: '1',
            unitPrice: '2.50',
          ),
        ],
      ),
    );
    return s.id;
  }

  setUp(() async {
    f = await SaleFixture.on(await openTestDb());
    await f.seedShop(kShop, businessId: 'biz-1');
    f.clock = DateTime.utc(2026, 11, 16, 8);
    history = LocalSalesHistory(db: f.odb, tenantId: () => 'biz-1');
    for (final c in [
      (_ali, 'علي أحمد', '+249912776979'),
      (_sara, 'Sara Hassan', '0123456789'),
    ]) {
      await f.db.insert('customers', {
        'id': c.$1,
        'name': c.$2,
        'phone': c.$3,
        'json': '{}',
      });
    }
  });
  tearDown(() async {
    f.notifier.dispose();
    await f.db.close();
  });

  Future<List<String>> find(String q) async => [
    for (final i in (await history.page(page: 1, search: q)).items) i.id!,
  ];

  test('a sale shows its customer name; anonymous stays anonymous', () async {
    final a = await sell(_ali);
    final w = await sell(null);
    final items = (await history.page(page: 1)).items;
    expect(items.firstWhere((i) => i.id == a).customerName, 'علي أحمد');
    expect(items.firstWhere((i) => i.id == w).customerId, isNull);
    expect(items.firstWhere((i) => i.id == w).customerName, isNull);
  });

  test(
    'unresolved customer keeps its id (never a confirmed walk-in)',
    () async {
      final id = await sell('cccccccc-cccc-4ccc-8ccc-cccccccccccc');
      final item = (await history.page(page: 1)).items.single;
      expect(item.id, id);
      expect(item.customerId, isNotNull);
      expect(item.customerName, isNull);
    },
  );

  test('search by Arabic and English customer name', () async {
    final a1 = await sell(_ali);
    final a2 = await sell(_ali);
    final s1 = await sell(_sara);
    await sell(null);
    expect(await find('أحمد'), unorderedEquals([a1, a2]));
    expect(await find('sara'), [s1]);
    expect(await find('nobody'), isEmpty);
  });

  test('search by phone: local, international, Arabic-Indic digits', () async {
    final a = await sell(_ali);
    await sell(_sara);
    expect(await find('0912776979'), [a]);
    expect(await find('912776979'), [a]);
    expect(await find('+249 912 776 979'), [a]);
    expect(await find('٠٩١٢٧٧٦٩٧٩'), [a]);
  });

  test('search is scoped to the business', () async {
    await sell(_ali);
    final other = LocalSalesHistory(db: f.odb, tenantId: () => 'biz-2');
    expect((await other.page(page: 1, search: 'أحمد')).items, isEmpty);
  });

  test('receipt search still works and the count matches the query', () async {
    final a = await sell(_ali);
    await sell(_sara);
    final item = (await history.page(
      page: 1,
    )).items.firstWhere((i) => i.id == a);
    final res = await history.page(page: 1, search: item.displayRef);
    expect(res.items.map((e) => e.id), [a]);
    expect(res.totalCount, 1);
  });

  test('phoneTail ignores text and short numbers', () {
    expect(LocalSalesHistory.phoneTail('ali'), isNull);
    expect(LocalSalesHistory.phoneTail('12'), isNull);
    expect(LocalSalesHistory.phoneTail('0912776979'), '912776979');
    expect(LocalSalesHistory.phoneTail('+249912776979'), '912776979');
  });
}
