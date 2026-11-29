import 'dart:async';

import 'package:amana_pos/core/sync/db_change_notifier.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/core/time/business_day.dart';
import 'package:amana_pos/features/sales_history/data/models/sale_history_item.dart';
import 'package:amana_pos/features/sales_history/domain/usecases/sales_history_usecase.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

part 'sales_history_event.dart';
part 'sales_history_state.dart';

class SalesHistoryBloc extends Bloc<SalesHistoryEvent, SalesHistoryState> {
  final SalesHistoryUseCase _useCase;

  /// Date presets (today, last 7 days...) are cut from the business day.
  final BusinessClock _clock;

  static const int _pageSize = 20;
  static const Duration _searchDebounce = Duration(milliseconds: 450);

  Timer? _searchTimer;

  /// Tables whose change makes the list stale (sales and their refunds).
  static const Set<String> _watched = {'sales', 'sale_items', 'sale_refunds'};
  static const Duration _changeDebounce = Duration(milliseconds: 250);

  StreamSubscription<Set<String>>? _changesSub;
  Timer? _changeTimer;

  /// Bumped per silent refresh and per user-driven load, so an older answer
  /// never overwrites a newer one.
  int _gen = 0;

  /// Selected POS shop, read on every page (sync engine on: the local list
  /// is per shop like the Home dashboard). Null keeps the legacy request.
  final String? Function()? _shopId;

  SalesHistoryBloc({
    required SalesHistoryUseCase useCase,
    required BusinessClock clock,
    String? Function()? shopId,

    /// `DbChangeNotifier.changes`. Defaults to the app notifier when it is
    /// registered, so the list follows sync pushes and pulls.
    Stream<Set<String>>? changes,
  }) : _useCase = useCase,
       _clock = clock,
       _shopId = shopId,
       super(SalesHistoryState.initial()) {
    _changesSub = (changes ?? _defaultChanges())?.listen(_onTablesChanged);
    on<SalesHistoryChangedSilently>(_onChangedSilently);
    on<SalesHistoryStarted>(_onStarted);
    on<SalesHistoryLoadMore>(_onLoadMore);
    on<SalesHistoryRefreshed>(_onRefreshed);
    on<SalesHistorySearchChanged>(_onSearchChanged);
    on<SalesHistoryFiltersChanged>(_onFiltersChanged);
    on<SalesHistoryItemReplaced>(_onItemReplaced);
  }

  BusinessDay? _anchor;
  BusinessDay get _anchorDay => _anchor ??= _clock.today();

  static Stream<Set<String>>? _defaultChanges() =>
      GetIt.I.isRegistered<DbChangeNotifier>()
      ? GetIt.I<DbChangeNotifier>().changes
      : null;

  void _onTablesChanged(Set<String> tables) {
    if (tables.intersection(_watched).isEmpty) return;
    _changeTimer?.cancel();
    _changeTimer = Timer(_changeDebounce, () {
      if (!isClosed) add(const SalesHistoryChangedSilently());
    });
  }

  /// Re-reads the rows already on screen without a skeleton. Skipped while a
  /// user-driven load is in flight (it reads fresh data anyway).
  Future<void> _onChangedSilently(
    SalesHistoryChangedSilently _,
    Emitter<SalesHistoryState> emit,
  ) async {
    if (state.status != SalesHistoryBlocStatus.loaded) return;
    final query = state.searchQuery.trim();
    final f = state.filters;
    final range = f.rangeOn(_anchorDay);
    final loadedPages = state.currentPage < 1 ? 1 : state.currentPage;
    final gen = ++_gen;
    final result = await _useCase.getSalesPage(
      page: 1,
      pageSize: _pageSize * loadedPages,
      search: query.isEmpty ? null : query,
      shopId: _shopId?.call(),
      status: f.status,
      paymentMethod: f.payment,
      dateFrom: range?.from,
      dateTo: range?.to,
      onlyUnsynced: f.onlyUnsynced,
    );
    if (emit.isDone || gen != _gen) return;
    if (state.status != SalesHistoryBlocStatus.loaded) return;
    if (state.searchQuery.trim() != query || state.filters != f) return;
    // A failed background read keeps what is on screen.
    result.fold((_) {}, (pageData) {
      final seen = <String>{};
      emit(
        state.copyWith(
          items: [
            for (final item in pageData.items)
              if (seen.add(item.clientSaleId)) item,
          ],
          hasMore: pageData.hasMore,
          totalCount: pageData.totalCount,
        ),
      );
    });
  }

  @override
  Future<void> close() {
    _searchTimer?.cancel();
    _changeTimer?.cancel();
    _changesSub?.cancel();
    return super.close();
  }

  Future<void> _onStarted(
    SalesHistoryStarted _,
    Emitter<SalesHistoryState> emit,
  ) async {
    // Guard: don't re-fetch while already loading or data already present.
    if (state.isLoading || state.items.isNotEmpty) return;
    emit(state.copyWith(status: SalesHistoryBlocStatus.loading));
    await _fetchPage(emit, page: 1, replace: true);
  }

  Future<void> _onLoadMore(
    SalesHistoryLoadMore _,
    Emitter<SalesHistoryState> emit,
  ) async {
    if (!state.hasMore || state.isLoading) return;
    emit(state.copyWith(status: SalesHistoryBlocStatus.loadingMore));
    await _fetchPage(emit, page: state.currentPage + 1, replace: false);
  }

  Future<void> _onRefreshed(
    SalesHistoryRefreshed _,
    Emitter<SalesHistoryState> emit,
  ) async {
    _searchTimer?.cancel();
    emit(
      state.copyWith(
        status: SalesHistoryBlocStatus.loading,
        items: [],
        currentPage: 0,
        hasMore: true,
        clearError: true,
        clearTotal: true,
      ),
    );
    await _fetchPage(emit, page: 1, replace: true);
  }

  Future<void> _onSearchChanged(
    SalesHistorySearchChanged event,
    Emitter<SalesHistoryState> emit,
  ) async {
    _searchTimer?.cancel();

    emit(
      state.copyWith(
        searchQuery: event.query,
        items: [],
        currentPage: 0,
        hasMore: true,
        clearError: true,
      ),
    );

    final completer = Completer<void>();
    _searchTimer = Timer(_searchDebounce, completer.complete);
    await completer.future;

    if (isClosed || emit.isDone) return;

    emit(state.copyWith(status: SalesHistoryBlocStatus.loading));
    await _fetchPage(emit, page: 1, replace: true);
  }

  Future<void> _onFiltersChanged(
    SalesHistoryFiltersChanged event,
    Emitter<SalesHistoryState> emit,
  ) async {
    _searchTimer?.cancel();
    emit(
      state.copyWith(
        filters: event.filters,
        status: SalesHistoryBlocStatus.loading,
        items: [],
        currentPage: 0,
        hasMore: true,
        clearError: true,
        clearTotal: true,
      ),
    );
    await _fetchPage(emit, page: 1, replace: true);
  }

  void _onItemReplaced(
    SalesHistoryItemReplaced event,
    Emitter<SalesHistoryState> emit,
  ) {
    emit(
      state.copyWith(
        items: [
          for (final item in state.items)
            if (item.id != null && item.id == event.sale.id)
              event.sale
            else
              item,
        ],
      ),
    );
  }

  Future<void> _fetchPage(
    Emitter<SalesHistoryState> emit, {
    required int page,
    required bool replace,
  }) async {
    final query = state.searchQuery.trim();
    _gen++; // invalidates any in-flight silent refresh

    final f = state.filters;
    // Relative presets ("Today") are resolved once per fresh load: later
    // pages and background refreshes keep that day, so a business midnight
    // never mixes two windows in one list.
    if (replace) _anchor = _clock.today();
    final range = f.rangeOn(_anchorDay);
    final result = await _useCase.getSalesPage(
      page: page,
      pageSize: _pageSize,
      search: query.isEmpty ? null : query,
      shopId: _shopId?.call(),
      status: f.status,
      paymentMethod: f.payment,
      dateFrom: range?.from,
      dateTo: range?.to,
      onlyUnsynced: f.onlyUnsynced,
    );

    if (emit.isDone) return;
    // A newer search or filter change replaced this request: drop the result.
    if (state.searchQuery.trim() != query || state.filters != f) return;

    result.fold(
      (error) => emit(
        state.copyWith(
          status: replace
              ? SalesHistoryBlocStatus.failure
              : SalesHistoryBlocStatus.loaded,
          errorMessage: error,
        ),
      ),

      (pageData) {
        final raw = replace
            ? pageData.items
            : [...state.items, ...pageData.items];

        final seen = <String>{};
        final deduped = [
          for (final item in raw)
            if (seen.add(item.clientSaleId)) item,
        ];

        emit(
          state.copyWith(
            items: deduped,
            status: SalesHistoryBlocStatus.loaded,
            currentPage: page,
            hasMore: pageData.hasMore,
            totalCount: pageData.totalCount,
            clearError: true,
          ),
        );
      },
    );
  }
}
