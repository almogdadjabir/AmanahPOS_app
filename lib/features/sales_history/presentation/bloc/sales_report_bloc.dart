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
  final DateTime Function() _clock;

  /// Bumped by every request; a response that finds a newer token is stale
  /// (the range changed while it was in flight) and is dropped.
  int _seq = 0;

  SalesReportBloc({
    required SalesHistoryUseCase useCase,
    ReportCacheStore? cache,
    DateTime Function()? clock,
  }) : _useCase = useCase,
       _cache = cache,
       _clock = clock ?? DateTime.now,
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
    emit(
      state.copyWith(
        status: SalesReportBlocStatus.loading,
        preset: event.preset,
        customRange: event.customRange,
        clearReport: true,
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
    final (from, to) = _resolvedDates;
    final prevRange = previousRange(state.preset, from, to);
    // Both periods at once. The previous one only decorates the screen: any
    // failure there is a null, never an error.
    final previousF = _previous(prevRange);
    final result = await _useCase.getSalesReport(from: from, to: to);
    final previous = await previousF;
    if (emit.isDone || token != _seq) return;

    if (result.isRight()) {
      final report = result.fold((_) => null, (r) => r)!;
      final now = _clock();
      final cache = _cache;
      if (cache != null) {
        // The copy is a convenience: a failed write must not break the screen.
        cache
            .write(ReportCacheStore.keyFor(from, to), report, previous)
            .catchError((_) {});
      }
      emit(
        state.copyWith(
          status: SalesReportBlocStatus.loaded,
          report: report,
          previous: previous,
          clearPrevious: previous == null,
          updatedAt: now,
          offline: false,
          clearError: true,
        ),
      );
      return;
    }

    CachedReport? cached;
    try {
      cached = await _cache?.read(ReportCacheStore.keyFor(from, to));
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

  Future<SalesReport?> _previous(DayRange r) async {
    try {
      final res = await _useCase.getSalesReport(from: r.from, to: r.to);
      final rep = res.fold((_) => null, (x) => x);
      return (rep == null || rep.isEmpty) ? null : rep;
    } catch (_) {
      return null;
    }
  }

  (DateTime, DateTime) get _resolvedDates {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return switch (state.preset) {
      ReportPreset.today => (today, today),
      ReportPreset.yesterday => (
        today.subtract(const Duration(days: 1)),
        today.subtract(const Duration(days: 1)),
      ),
      ReportPreset.thisWeek => (
        today.subtract(Duration(days: today.weekday - 1)),
        today,
      ),
      ReportPreset.thisMonth => (DateTime(now.year, now.month, 1), today),
      ReportPreset.custom => (
        state.customRange?.start ?? today,
        state.customRange?.end ?? today,
      ),
    };
  }
}
