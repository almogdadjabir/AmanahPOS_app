import 'package:amana_pos/common/app_progress/app_progress_cubit.dart';
import 'package:amana_pos/core/api/request_handler.dart';
import 'package:amana_pos/core/offline/data/offline_local_cache.dart';
import 'package:amana_pos/core/permissions/app_permissions.dart';
import 'package:amana_pos/features/inventory/data/repository_impl/inventory_repo_impl.dart';
import 'package:amana_pos/features/inventory/domain/stock_service.dart';
import 'package:amana_pos/features/inventory/domain/usecases/inventory_usecase.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/inventory_bloc.dart';
import 'package:amana_pos/features/pos/domain/sale_service.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../core/sync/support/test_db.dart';
import '../pos/support/sale_fixture.dart';

class _Handler extends Mock implements RequestHandler {}

void main() {
  setUpAll(() {
    if (!getIt.isRegistered<AppProgressCubit>()) {
      getIt.registerSingleton<AppProgressCubit>(AppProgressCubit());
    }
  });

  late SaleFixture f;
  late InventoryBloc bloc;

  setUp(() async {
    f = await SaleFixture.on(await openTestDb());
    final repo = InventoryRepoImpl(
      _Handler(),
      stockService: () => StockService(
        writer: f.writer,
        actor: () => const StockActor(
          businessType: AppBusinessType.shop,
          role: AppUserRole.manager,
          shopId: kShop,
        ),
        now: () => f.clock,
      ),
      expiryAddSynced: () async => false,
    );
    bloc = InventoryBloc(
      useCase: InventoryUseCase(repository: repo),
      offlineLocalCache: OfflineLocalCache(f.odb),
      isOnline: () async => true,
      changes: f.notifier.changes,
    );
  });

  tearDown(() async {
    await bloc.close();
    f.notifier.dispose();
    await f.db.close();
  });

  String? qtyOf(InventoryState s, String productId) {
    for (final r in s.stockList) {
      if (r.product == productId) return r.quantity;
    }
    return null;
  }

  test('stock list refreshes silently when a sale (or a pull) changes stock '
      'underneath, without a loading state', () async {
    bloc.add(const OnInventoryInitial());
    final first = await bloc.stream.firstWhere(
      (s) => s.status == InventoryStatus.success,
    );
    expect(double.parse(qtyOf(first, kP1)!), 10.0);

    final seen = <InventoryStatus>[];
    final sub = bloc.stream.listen((s) => seen.add(s.status));

    await f.service().createSale(
      const SaleDraft(
        shopId: kShop,
        paymentMethod: 'cash',
        lines: [
          SaleDraftLine.product(
            productId: kP1,
            productName: 'Tea',
            quantity: '3',
            unitPrice: '2.50',
          ),
        ],
      ),
    );

    final next = await bloc.stream
        .firstWhere((s) => double.tryParse(qtyOf(s, kP1) ?? '') == 7.0)
        .timeout(const Duration(seconds: 3));
    await sub.cancel();

    expect(next.status, InventoryStatus.success);
    expect(seen, everyElement(InventoryStatus.success));
  });

  test('changes to unrelated tables do not re-read, and closing the bloc '
      'cancels the subscription', () async {
    bloc.add(const OnInventoryInitial());
    await bloc.stream.firstWhere((s) => s.status == InventoryStatus.success);

    final emitted = <InventoryState>[];
    final sub = bloc.stream.listen(emitted.add);
    f.notifier.notify({'customers'});
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(emitted, isEmpty);

    await sub.cancel();
    await bloc.close();
    // No listener left: notifying after close must not throw or add events.
    f.notifier.notify({'stock'});
  });

  test('a second add while the first is still writing is ignored', () async {
    bloc.add(const OnInventoryInitial());
    await bloc.stream.firstWhere((s) => s.status == InventoryStatus.success);

    bloc
      ..add(const OnRemoveStock(productId: kP1, shopId: kShop, quantity: '1'))
      ..add(const OnRemoveStock(productId: kP1, shopId: kShop, quantity: '1'));
    await bloc.stream.firstWhere(
      (s) => s.submitStatus == InventorySubmitStatus.success,
    );
    await Future<void>.delayed(const Duration(milliseconds: 100));

    final rows = await f.db.query('outbox', where: "entity = 'stock'");
    expect(rows, hasLength(1));
  });
}
