import 'package:amana_pos/core/offline/offline_db.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/features/sales_history/data/local/report_cache_store.dart';
import 'package:amana_pos/features/sales_history/data/models/sales_report_dto.dart';
import 'package:amana_pos/features/sales_history/domain/usecases/sales_history_usecase.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_bloc.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_event.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../core/sync/support/test_db.dart';
import '../../report_fixtures.dart';

class _UseCase extends Mock implements SalesHistoryUseCase {}

Future<SalesReportState> _settle(SalesReportBloc b) => b.stream.firstWhere(
  (s) =>
      s.status == SalesReportBlocStatus.loaded ||
      s.status == SalesReportBlocStatus.failure,
);

void main() {
  late _UseCase useCase;
  setUpAll(() => registerFallbackValue(DateTime(2026)));
  setUp(() => useCase = _UseCase());

  void stub(Future<Either<String?, SalesReport>> Function(DateTime from) f) {
    when(
      () => useCase.getSalesReport(
        from: any(named: 'from'),
        to: any(named: 'to'),
        shopId: any(named: 'shopId'),
        timezone: any(named: 'timezone'),
      ),
    ).thenAnswer((i) => f(i.namedArguments[#from] as DateTime));
  }

  test('loads the previous period beside the current one', () async {
    stub((_) async => right(weekReport()));
    final bloc = SalesReportBloc(
      clock: BusinessClock(timezone: () => null),
      useCase: useCase,
    );
    final s = await _settle(bloc);
    expect(s.report, isNotNull);
    expect(s.previous, isNotNull);
    expect(s.offline, isFalse);
    expect(s.updatedAt, isNotNull);
    // Two requests: today and yesterday.
    verify(
      () => useCase.getSalesReport(
        from: any(named: 'from'),
        to: any(named: 'to'),
        shopId: any(named: 'shopId'),
        timezone: any(named: 'timezone'),
      ),
    ).called(2);
    await bloc.close();
  });

  test('both periods are cut for the selected shop, like Home', () async {
    stub((_) async => right(weekReport()));
    final bloc = SalesReportBloc(
      clock: BusinessClock(timezone: () => null),
      useCase: useCase,
      shopId: () => 'shop-a',
    );
    await _settle(bloc);
    verify(
      () => useCase.getSalesReport(
        from: any(named: 'from'),
        to: any(named: 'to'),
        shopId: 'shop-a',
        timezone: any(named: 'timezone'),
      ),
    ).called(2);
    await bloc.close();
  });

  test('a failing previous period never fails the screen', () async {
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, today.day);
    stub((from) async {
      if (from == day) return right(weekReport());
      throw StateError('previous failed');
    });
    final bloc = SalesReportBloc(
      clock: BusinessClock(timezone: () => null),
      useCase: useCase,
    );
    final s = await _settle(bloc);
    expect(s.status, SalesReportBlocStatus.loaded);
    expect(s.report, isNotNull);
    expect(s.previous, isNull);
    await bloc.close();
  });

  test('an empty previous period is dropped (no change pill)', () async {
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, today.day);
    stub((from) async {
      if (from == day) return right(weekReport());
      return right(
        SalesReport(
          rangeFrom: '',
          rangeTo: '',
          currency: 'SDG',
          summary: const SalesReportSummary(
            grossSalesAmount: 0,
            netSalesAmount: 0,
            salesCount: 0,
            averageSaleAmount: 0,
            refundAmount: 0,
            refundCount: 0,
          ),
          trend: const SalesTrend(interval: 'hour', points: []),
          paymentMethods: const [],
          topProducts: const [],
          topCategories: const [],
          peakHours: const [],
          dayOfWeek: const [],
        ),
      );
    });
    final bloc = SalesReportBloc(
      clock: BusinessClock(timezone: () => null),
      useCase: useCase,
    );
    final s = await _settle(bloc);
    expect(s.previous, isNull);
    await bloc.close();
  });

  test('offline shows the last loaded report, marked offline', () async {
    final OfflineDb odb = await openTestDb();
    final cache = ReportCacheStore(
      odb,
      clock: () => DateTime(2026, 11, 29, 14, 5),
    );
    stub((_) async => right(weekReport()));
    final first = SalesReportBloc(
      clock: BusinessClock(timezone: () => null),
      useCase: useCase,
      cache: cache,
    );
    await _settle(first);
    // The cache write is not awaited by the bloc: give it a moment.
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await first.close();

    stub((_) async => left(null));
    final second = SalesReportBloc(
      clock: BusinessClock(timezone: () => null),
      useCase: useCase,
      cache: cache,
    );
    final s = await _settle(second);
    expect(s.status, SalesReportBlocStatus.loaded);
    expect(s.offline, isTrue);
    expect(s.report!.summary.salesCount, 212);
    expect(s.previous, isNotNull);
    expect(s.updatedAt!.hour, 14);
    await second.close();
  });

  test('offline with nothing cached is a failure', () async {
    final odb = await openTestDb();
    stub((_) async => left(null));
    final bloc = SalesReportBloc(
      clock: BusinessClock(timezone: () => null),
      useCase: useCase,
      cache: ReportCacheStore(odb),
    );
    final s = await _settle(bloc);
    expect(s.status, SalesReportBlocStatus.failure);
  });

  test('the cache keeps only the newest ranges', () async {
    final odb = await openTestDb();
    final cache = ReportCacheStore(odb);
    for (var i = 1; i <= ReportCacheStore.maxEntries + 3; i++) {
      await cache.write(
        ReportCacheStore.keyFor(DateTime(2026, 1, i), DateTime(2026, 1, i)),
        weekReport(),
        null,
      );
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    final db = await odb.database;
    final n = (await db.query(ReportCacheStore.table)).length;
    expect(n, ReportCacheStore.maxEntries);
    expect(
      await cache.read(
        ReportCacheStore.keyFor(DateTime(2026, 1, 1), DateTime(2026, 1, 1)),
      ),
      isNull,
    );
  });

  test('range change event keeps the existing preset flow', () async {
    stub((_) async => right(weekReport()));
    final bloc = SalesReportBloc(
      clock: BusinessClock(timezone: () => null),
      useCase: useCase,
    );
    await _settle(bloc);
    bloc.add(const SalesReportRangeChanged(preset: ReportPreset.thisWeek));
    final s = await bloc.stream.firstWhere(
      (s) => s.status == SalesReportBlocStatus.loaded,
    );
    expect(s.preset, ReportPreset.thisWeek);
    await bloc.close();
  });
}
