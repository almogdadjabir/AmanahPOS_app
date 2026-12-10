import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/features/pos/domain/sale_service.dart';
import 'package:amana_pos/features/sales_history/data/local/local_sales_history.dart';
import 'package:amana_pos/features/sales_history/data/local/local_sales_report.dart';
import 'package:amana_pos/features/sales_history/data/models/sale_history_item.dart';
import 'package:amana_pos/features/sales_history/data/repository_impl/sales_history_repo_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../../core/sync/support/test_db.dart';
import '../../../pos/support/sale_fixture.dart';

void main() {
  test('lists local sales', () async {
    final f = await SaleFixture.on(await openTestDb());
    await f.seedShop(kShop);
    addTearDown(() async {
      f.notifier.dispose();
      await f.db.close();
    });
    final repo = SalesHistoryRepoImpl(
      localHistory: LocalSalesHistory(db: f.odb, tenantId: () => 'biz-1'),
      localReport: LocalSalesReport(db: f.odb, tenantId: () => 'biz-1'),
      clock: BusinessClock(timezone: () => 'Africa/Khartoum'),
    );

    // 23:30 Khartoum on 2026-11-16 (21:30Z): a business-day "today" sale.
    f.clock = DateTime.utc(2026, 11, 16, 21, 30);
    final sale = await f.service().createSale(
      const SaleDraft(
        shopId: kShop,
        paymentMethod: 'cash',
        lines: [
          SaleDraftLine.product(
            productId: kP1,
            productName: 'Tea',
            quantity: '2',
            unitPrice: '2.50',
          ),
        ],
      ),
    );

    final res = await repo.getSalesPage(
      page: 1,
      dateFrom: DateTime(2026, 11, 16),
      dateTo: DateTime(2026, 11, 16),
    );
    final page = res.getOrElse((_) => throw StateError('failed'));
    expect(page.items.single.id, sale.id);
    expect(page.items.single.total, 5.0);
    expect(page.items.single.status, SaleHistoryStatus.completed);
    expect(page.items.single.isOfflinePending, isTrue);
    expect(page.hasMore, isFalse);

    final next = (await repo.getSalesPage(
      page: 1,
      dateFrom: DateTime(2026, 11, 17),
      dateTo: DateTime(2026, 11, 17),
    )).getOrElse((_) => throw StateError('failed'));
    expect(next.items, isEmpty);
  });

  test('getSalesReport reads the local sales, no network needed', () async {
    final f = await SaleFixture.on(await openTestDb());
    await f.seedShop(kShop);
    addTearDown(() async {
      f.notifier.dispose();
      await f.db.close();
    });
    final repo = SalesHistoryRepoImpl(
      localHistory: LocalSalesHistory(db: f.odb, tenantId: () => 'biz-1'),
      localReport: LocalSalesReport(db: f.odb, tenantId: () => 'biz-1'),
      clock: BusinessClock(timezone: () => 'Africa/Khartoum'),
    );
    f.clock = DateTime.utc(2026, 11, 16, 21, 30); // 23:30 Khartoum
    await f.service().createSale(
      const SaleDraft(
        shopId: kShop,
        paymentMethod: 'cash',
        lines: [
          SaleDraftLine.product(
            productId: kP1,
            productName: 'Tea',
            quantity: '2',
            unitPrice: '2.50',
          ),
        ],
      ),
    );

    final report = (await repo.getSalesReport(
      from: DateTime(2026, 11, 16),
      to: DateTime(2026, 11, 16),
    )).getOrElse((_) => throw StateError('failed'));

    expect(report.summary.salesCount, 1);
    expect(report.summary.grossSalesAmount, 5.0);
    expect(report.trend.points[23].salesCount, 1);
  });

  // Sales pulled from another device carry no line snapshot.
  test('a pulled line takes its unit from the local product', () async {
    final f = await SaleFixture.on(await openTestDb());
    await f.seedShop(kShop);
    addTearDown(() async {
      f.notifier.dispose();
      await f.db.close();
    });
    f.clock = DateTime.utc(2026, 11, 16, 10);
    final sale = await f.service().createSale(
      const SaleDraft(
        shopId: kShop,
        paymentMethod: 'cash',
        lines: [
          SaleDraftLine.product(
            productId: kP1,
            productName: 'Meat',
            quantity: '2',
            unitPrice: '2.50',
          ),
        ],
      ),
    );
    await f.db.insert('products', {
      'id': kP1,
      'json': '{"id":"$kP1","unit":"kg"}',
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    final read = await LocalSalesHistory(
      db: f.odb,
      tenantId: () => 'biz-1',
    ).byId(sale.id);
    expect(read!.items.single.unit, 'kg');
  });
}
