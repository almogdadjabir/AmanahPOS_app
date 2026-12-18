import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/core/time/business_day.dart';
import 'package:amana_pos/features/sales_history/data/local/report_cache_store.dart';
import 'package:amana_pos/features/sales_history/data/models/sales_report_dto.dart';
import 'package:amana_pos/features/sales_history/domain/usecases/sales_history_usecase.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/report_range_math.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_event.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SalesReportBloc extends Bloc<SalesReportEvent, SalesReportState> {
  final SalesHistoryUseCase _useCase;
  final ReportCacheStore? _cache;
  final BusinessClock _clock;

  /// The selected POS shop (null: every shop), like Home and History.
  final String? Function()? _shopId;

  /// Bumped by every request; a response that finds a newer token is stale
  /// (the range changed while it was in flight) and is dropped.
  int _seq = 0;

  SalesReportBloc({
    required SalesHistoryUseCase useCase,
    required BusinessClock clock,
    ReportCacheStore? cache,
    String? Function()? shopId,
  }) : _useCase = useCase,
       _shopId = shopId,
       _cache = cache,
       _clock = clock,
       super(const SalesReportState()) {
    on<SalesReportRangeChanged>(_onRangeChanged);
    on<SalesReportRefreshed>(_onRefreshed);
    add(const SalesReportRangeChanged(preset: ReportPreset.today));
  }

  Future<void> _onRangeChanged(
    SalesReportRangeChanged event,
    Emitter<SalesReportState> emit,
  ) async {
    final token = ++_seq;
    // The old numbers stay on screen until the new ones arrive.
    emit(
      state.copyWith(
        status: SalesReportBlocStatus.loading,
        preset: event.preset,
        offset: event.offset,
        customRange: event.customRange,
        offline: false,
        clearCustomRange: event.preset != ReportPreset.custom,
      ),
    );
    await _fetch(emit, token);
  }

  Future<void> _onRefreshed(
    SalesReportRefreshed event,
    Emitter<SalesReportState> emit,
  ) async {
    final token = ++_seq;
    emit(state.copyWith(status: SalesReportBlocStatus.loading));
    await _fetch(emit, token);
  }

  Future<void> _fetch(Emitter<SalesReportState> emit, int token) async {
    final (:from, :to) = resolveRange(
      state.preset,
      _clock.today(),
      customRange: state.customRange,
      offset: state.offset,
    );
    final prevRange = previousRange(
      state.preset,
      from,
      to,
      offset: state.offset,
    );
    // Both periods at once. The previous one only decorates the screen: any
    // failure there is a null, never an error.
    final previousF = _previous(prevRange);
    // A period still running is compared with the same elapsed time of the
    // one before it: today by now, this week and this month so far.
    final running =
        state.offset == 0 &&
        (state.preset == ReportPreset.today ||
            state.preset == ReportPreset.thisWeek ||
            state.preset == ReportPreset.thisMonth);
    final soFarF = running
        ? _previous(
            prevRange,
            within: _clock.now().toUtc().difference(
              BusinessDay.fromDate(from).startUtc(_clock.zone),
            ),
          )
        : Future<SalesReport?>.value();
    final result = await _useCase.getSalesReport(
      from: from,
      to: to,
      shopId: _shopId?.call(),
    );
    final previous = await previousF;
    final soFar = await soFarF;
    if (emit.isDone || token != _seq) return;

    if (result.isRight()) {
      final report = result.fold((_) => null, (r) => r)!;
      final now = _clock.now();
      final cache = _cache;
      if (cache != null) {
        // The copy is a convenience: a failed write must not break the screen.
        cache
            .write(
              ReportCacheStore.keyFor(from, to, shopId: _shopId?.call()),
              report,
              previous,
            )
            .catchError((_) {});
      }
      emit(
        state.copyWith(
          status: SalesReportBlocStatus.loaded,
          report: report,
          previous: previous,
          previousSoFar: soFar,
          clearPrevious: previous == null,
          from: from,
          to: to,
          updatedAt: now,
          offline: false,
          clearError: true,
        ),
      );
      return;
    }

    CachedReport? cached;
    try {
      cached = await _cache?.read(
        ReportCacheStore.keyFor(from, to, shopId: _shopId?.call()),
      );
    } catch (_) {
      cached = null;
    }
    if (emit.isDone || token != _seq) return;
    if (cached != null) {
      emit(
        state.copyWith(
          status: SalesReportBlocStatus.loaded,
          report: cached.report,
          previous: cached.previous,
          clearPrevious: cached.previous == null,
          from: from,
          to: to,
          updatedAt: cached.cachedAt,
          offline: true,
          clearError: true,
        ),
      );
      return;
    }
    emit(
      state.copyWith(
        status: SalesReportBlocStatus.failure,
        errorMessage: result.fold((e) => e, (_) => null),
      ),
    );
  }

  Future<SalesReport?> _previous(DayRange r, {Duration? within}) async {
    try {
      final res = await _useCase.getSalesReport(
        from: r.from,
        to: r.to,
        shopId: _shopId?.call(),
        within: within,
      );
      final rep = res.fold((_) => null, (x) => x);
      return (rep == null || rep.isEmpty) ? null : rep;
    } catch (_) {
      return null;
    }
  }
}
