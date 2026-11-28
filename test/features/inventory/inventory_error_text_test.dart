import 'package:amana_pos/common/app_progress/app_progress_cubit.dart';
import 'package:amana_pos/core/api/request_handler.dart';
import 'package:amana_pos/core/errors/friendly_error.dart';
import 'package:amana_pos/core/offline/data/offline_local_cache.dart';
import 'package:amana_pos/features/inventory/data/models/requests/add_stock_request_dto.dart';
import 'package:amana_pos/features/inventory/data/repository_impl/inventory_repo_impl.dart';
import 'package:amana_pos/features/inventory/domain/usecases/inventory_usecase.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/expiry_bloc.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/expiry_report_bloc.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/inbound_bloc.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/inventory_bloc.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/stock_levels_bloc.dart';
import 'package:amana_pos/features/users/data/models/movement_type.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import '../../core/sync/support/test_db.dart';
import '../pos/support/sale_fixture.dart';

class _UseCase extends Mock implements InventoryUseCase {}

class _Handler extends Mock implements RequestHandler {}

void main() {
  setUpAll(() {
    if (!getIt.isRegistered<AppProgressCubit>()) {
      getIt.registerSingleton<AppProgressCubit>(AppProgressCubit());
    }
  });

  const secret = 'SocketException: internal host 10.0.0.7 stack';

  group('a thrown exception never reaches the user as raw text', () {
    late _UseCase useCase;
    setUp(() {
      useCase = _UseCase();
      when(
        () => useCase.getStock(
          page: any(named: 'page'),
          pageSize: any(named: 'pageSize'),
        ),
      ).thenThrow(StateError(secret));
      when(
        () => useCase.getExpiryReport(
          status: any(named: 'status'),
          shopId: any(named: 'shopId'),
          page: any(named: 'page'),
        ),
      ).thenThrow(StateError(secret));
    });

    test('StockLevelsBloc', () async {
      final bloc = StockLevelsBloc(useCase: useCase)
        ..add(const OnStockLevelsStarted());
      final s = await bloc.stream.firstWhere(
        (s) => s.status == StockLevelsStatus.failure,
      );
      expect(s.responseError, friendlyError(StateError(secret)));
      expect(s.responseError, isNot(contains('10.0.0.7')));
      await bloc.close();
    });

    test('ExpiryReportBloc', () async {
      final bloc = ExpiryReportBloc(useCase: useCase)
        ..add(const OnExpiryReportStarted());
      final s = await bloc.stream.firstWhere(
        (s) => s.status == ExpiryReportStatus.failure,
      );
      expect(s.responseError, isNot(contains('10.0.0.7')));
      await bloc.close();
    });

    test('ExpiryBloc leaves the text to the screen (localised)', () async {
      when(
        () => useCase.getExpiryAlerts(
          page: any(named: 'page'),
          pageSize: any(named: 'pageSize'),
        ),
      ).thenAnswer((_) async => const Left(null));
      final bloc = ExpiryBloc(useCase: useCase)
        ..add(const OnExpiryAlertsInitial());
      final s = await bloc.stream.firstWhere(
        (s) => s.status == ExpiryStatus.failure,
      );
      expect(s.error, isNull);
      await bloc.close();
    });
  });

  test('InboundBloc load error is '
      'friendly text', () async {
    final f = await SaleFixture.on(await openTestDb());
    final useCase = _UseCase();
    when(
      () => useCase.getInboundList(
        shopId: any(named: 'shopId'),
        vendorId: any(named: 'vendorId'),
        page: any(named: 'page'),
        pageSize: any(named: 'pageSize'),
      ),
    ).thenThrow(StateError(secret));
    final inbound = InboundBloc(
      useCase: useCase,
      offlineLocalCache: OfflineLocalCache(f.odb),
      isOnline: () async => true,
    )..add(const OnInboundStarted());
    final s = await inbound.stream.firstWhere(
      (s) => s.status == InboundStatus.failure,
    );
    expect(s.responseError, isNot(contains('10.0.0.7')));
    await inbound.close();

    f.notifier.dispose();
    await f.db.close();
  });

  test('a stock write that fails for an unknown reason is a FAILURE with no '
      'English text (the screen shows its localised message)', () async {
    final f = await SaleFixture.on(await openTestDb());
    final repo = InventoryRepoImpl(
      _Handler(),
      stockService: () => throw StateError(secret),
      expiryAddSynced: () async => false,
    );
    final result = await repo.addStock(
      const AddStockRequestDto(
        productId: kP1,
        shopId: kShop,
        quantity: '1',
        movementType: MovementType.in_,
      ),
    );
    expect(result.isLeft(), isTrue);
    expect(result.getLeft().toNullable(), isNull);

    final bloc = InventoryBloc(
      useCase: InventoryUseCase(repository: repo),
      offlineLocalCache: OfflineLocalCache(f.odb),
      isOnline: () async => true,
    )..add(const OnAddStock(productId: kP1, shopId: kShop, quantity: '1'));
    final s = await bloc.stream.firstWhere(
      (s) =>
          s.submitStatus != InventorySubmitStatus.loading &&
          s.submitStatus != InventorySubmitStatus.idle,
    );
    expect(s.submitStatus, InventorySubmitStatus.failure);
    expect(s.submitError, isNull);
    await bloc.close();
    f.notifier.dispose();
    await f.db.close();
  });
}
