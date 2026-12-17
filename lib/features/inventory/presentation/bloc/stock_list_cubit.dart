import 'dart:async';

import 'package:amana_pos/core/paging/keyset_window.dart';
import 'package:amana_pos/features/category/data/models/responses/category_response_dto.dart';
import 'package:amana_pos/features/inventory/data/local/stock_list_store.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class StockListState extends Equatable {
  const StockListState({
    this.filter = StockFilter.attention,
    this.query = '',
    this.counts = const StockCounts(),
    this.countsLoaded = false,
    this.version = 0,
    this.categoryId,
    this.categories = const [],
  });

  final StockFilter filter;
  final String query;
  final StockCounts counts;
  final bool countsLoaded;

  /// Bumped whenever the visible window changed.
  final int version;

  /// The category the list and the counts are narrowed to; null for all.
  final String? categoryId;
  final List<CategoryData> categories;

  bool get searching => query.isNotEmpty;

  StockListState copyWith({
    StockFilter? filter,
    String? query,
    StockCounts? counts,
    bool? countsLoaded,
    int? version,
    String? categoryId,
    bool clearCategory = false,
    List<CategoryData>? categories,
  }) => StockListState(
    filter: filter ?? this.filter,
    query: query ?? this.query,
    counts: counts ?? this.counts,
    countsLoaded: countsLoaded ?? this.countsLoaded,
    version: version ?? this.version,
    categoryId: clearCategory ? null : categoryId ?? this.categoryId,
    categories: categories ?? this.categories,
  );

  @override
  List<Object?> get props => [
    filter,
    query,
    counts,
    countsLoaded,
    version,
    categoryId,
    categories,
  ];
}

/// The Stock tab list: one bounded keyset window over the local database
/// plus O(1) chip counts. Search always looks at every product.
class StockListCubit extends Cubit<StockListState> {
  StockListCubit({
    required StockListStore store,
    required String? shopId,
    Stream<Set<String>>? changes,
    this.refreshDebounce = const Duration(milliseconds: 300),
    int pageSize = 40,
    int maxPages = 8,
  }) : _store = store,
       _shopId = shopId,
       _pageSize = pageSize,
       _maxPages = maxPages,
       super(const StockListState()) {
    _sub = changes?.listen(_onChange);
    _build();
    unawaited(refreshCounts());
    unawaited(loadCategories());
  }

  static const _tables = {'stock', 'products', 'expiry_batches'};

  final StockListStore _store;
  final Duration refreshDebounce;
  final int _pageSize;
  final int _maxPages;
  String? _shopId;
  StreamSubscription<Set<String>>? _sub;
  Timer? _timer;
  KeysetWindow<StockRow>? _window;
  int _countSeq = 0;

  String? get shopId => _shopId;
  int get itemCount => _window?.itemCount ?? 0;
  bool get windowReady => _window?.ready ?? false;
  bool get windowFailed => _window?.failed ?? false;
  bool get windowEmpty => _window?.isEmpty ?? false;
  int get loadedPages => _window?.loadedPages ?? 0;

  StockRow? itemAt(int i) => _window?.itemAt(i);

  void _onChange(Set<String> tables) {
    if (tables.contains('categories')) unawaited(loadCategories());
    if (tables.intersection(_tables).isEmpty) return;
    _timer?.cancel();
    _timer = Timer(refreshDebounce, () {
      if (isClosed) return;
      unawaited(refreshCounts());
      _window?.invalidate();
    });
  }

  void setShop(String? shopId) {
    if (shopId == _shopId) return;
    _shopId = shopId;
    _build();
    unawaited(refreshCounts());
  }

  void setFilter(StockFilter f) {
    if (f == state.filter) return;
    emit(state.copyWith(filter: f));
    _build();
  }

  /// Narrows the list and the counts to one category; null shows all.
  void setCategory(String? id) {
    if (id == state.categoryId) return;
    emit(state.copyWith(categoryId: id, clearCategory: id == null));
    _build();
    unawaited(refreshCounts());
  }

  Future<void> loadCategories() async {
    try {
      final list = await _store.categories();
      if (isClosed) return;
      emit(state.copyWith(categories: list));
      // A category deleted while it was selected must not keep filtering.
      final selected = state.categoryId;
      if (selected != null && !list.any((c) => c.id == selected)) {
        setCategory(null);
      }
    } catch (_) {
      // Keep the last list.
    }
  }

  /// A new query replaces the window at once; the answer of any earlier
  /// query is dropped with its window.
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
      final c = await _store.counts(shop, categoryId: state.categoryId);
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
    final category = state.categoryId;
    final PageFetch<StockRow> fetch = q.isNotEmpty
        ? (after, limit) => _store.searchPage(shop, q, after, limit)
        : switch (state.filter) {
            StockFilter.attention => (a, l) => _store.attentionPage(
              shop,
              a,
              l,
              categoryId: category,
            ),
            StockFilter.negative => (a, l) => _store.attentionPage(
              shop,
              a,
              l,
              categoryId: category,
              negativeOnly: true,
            ),
            StockFilter.all => (a, l) => _store.allPage(
              shop,
              a,
              l,
              categoryId: category,
            ),
            StockFilter.expiring => (a, l) => _store.expiringPage(
              shop,
              a,
              l,
              categoryId: category,
            ),
          };
    final w = KeysetWindow<StockRow>(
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
