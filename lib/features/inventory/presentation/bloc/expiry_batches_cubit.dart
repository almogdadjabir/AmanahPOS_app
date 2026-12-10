import 'dart:async';

import 'package:amana_pos/core/paging/keyset_window.dart';
import 'package:amana_pos/features/inventory/data/local/expiry_report_store.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ExpiryBatchesState extends Equatable {
  const ExpiryBatchesState({
    this.filter = BatchFilter.all,
    this.query = '',
    this.counts = const BatchCounts(),
    this.countsLoaded = false,
    this.version = 0,
  });

  final BatchFilter filter;
  final String query;
  final BatchCounts counts;
  final bool countsLoaded;

  /// Bumped whenever the visible window changed.
  final int version;

  bool get searching => query.isNotEmpty;

  ExpiryBatchesState copyWith({
    BatchFilter? filter,
    String? query,
    BatchCounts? counts,
    bool? countsLoaded,
    int? version,
  }) => ExpiryBatchesState(
    filter: filter ?? this.filter,
    query: query ?? this.query,
    counts: counts ?? this.counts,
    countsLoaded: countsLoaded ?? this.countsLoaded,
    version: version ?? this.version,
  );

  @override
  List<Object?> get props => [filter, query, counts, countsLoaded, version];
}

/// The "All batches" list: one bounded keyset window over the indexed expiry
/// date plus exact chip counts from one aggregate query.
class ExpiryBatchesCubit extends Cubit<ExpiryBatchesState> {
  ExpiryBatchesCubit({
    required ExpiryReportStore store,
    required String? shopId,
    BatchFilter filter = BatchFilter.all,
    this.productId,
    Stream<Set<String>>? changes,
    this.refreshDebounce = const Duration(milliseconds: 300),
    int pageSize = 40,
    int maxPages = 8,
  }) : _store = store,
       _shopId = shopId,
       _pageSize = pageSize,
       _maxPages = maxPages,
       super(ExpiryBatchesState(filter: filter)) {
    _sub = changes?.listen(_onChange);
    _build();
    unawaited(refreshCounts());
  }

  static const _tables = {'expiry_batches', 'products'};

  final ExpiryReportStore _store;

  /// Only this product's batches (from its page); null lists all.
  final String? productId;
  final Duration refreshDebounce;
  final int _pageSize;
  final int _maxPages;
  final String? _shopId;
  StreamSubscription<Set<String>>? _sub;
  Timer? _timer;
  KeysetWindow<ExpiryBatchRow>? _window;
  int _countSeq = 0;

  int get itemCount => _window?.itemCount ?? 0;
  bool get windowReady => _window?.ready ?? false;
  bool get windowFailed => _window?.failed ?? false;
  bool get windowEmpty => _window?.isEmpty ?? false;
  int get loadedPages => _window?.loadedPages ?? 0;
  ExpiryReportStore get store => _store;

  ExpiryBatchRow? itemAt(int i) => _window?.itemAt(i);

  void _onChange(Set<String> tables) {
    if (tables.intersection(_tables).isEmpty) return;
    _timer?.cancel();
    _timer = Timer(refreshDebounce, () {
      if (isClosed) return;
      unawaited(refreshCounts());
      _window?.invalidate();
    });
  }

  void setFilter(BatchFilter f) {
    if (f == state.filter) return;
    emit(state.copyWith(filter: f));
    _build();
  }

  void setQuery(String q) {
    final t = q.trim();
    if (t == state.query) return;
    emit(state.copyWith(query: t));
    _build();
  }

  Future<void> refreshCounts() async {
    final shop = _shopId;
    if (shop == null) return;
    final seq = ++_countSeq;
    try {
      final c = await _store.counts(shop, productId: productId);
      if (isClosed || seq != _countSeq) return;
      emit(state.copyWith(counts: c, countsLoaded: true));
    } catch (_) {
      // Keep the last counts.
    }
  }

  void reload() {
    _build();
    unawaited(refreshCounts());
  }

  void _build() {
    _window?.close();
    final shop = _shopId;
    if (shop == null) {
      _window = null;
      emit(state.copyWith(version: state.version + 1));
      return;
    }
    final q = state.query;
    final f = state.filter;
    final PageFetch<ExpiryBatchRow> fetch = q.isNotEmpty
        ? (a, l) => _store.searchPage(shop, f, q, a, l)
        : (a, l) => _store.batchesPage(shop, f, a, l, productId: productId);
    final w = KeysetWindow<ExpiryBatchRow>(
      fetch: fetch,
      pageSize: _pageSize,
      maxPages: _maxPages,
      onChanged: () {
        if (!isClosed) emit(state.copyWith(version: state.version + 1));
      },
    );
    _window = w;
    unawaited(w.loadFirst());
    emit(state.copyWith(version: state.version + 1));
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    await _sub?.cancel();
    _window?.close();
    return super.close();
  }
}
