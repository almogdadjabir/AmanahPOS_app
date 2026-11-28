import 'dart:async';

import 'package:amana_pos/core/sync/decimal3.dart';
import 'package:amana_pos/features/inventory/data/local/stock_list_store.dart';
import 'package:amana_pos/features/inventory/domain/stock_service.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Stock added during this visit to the finder, one line per product.
class AddedLine extends Equatable {
  const AddedLine(this.row, this.units);

  final StockRow row;
  final BigInt units;

  AddedLine plus(BigInt delta) => AddedLine(row, units + delta);

  @override
  List<Object?> get props => [row.id, units];
}

class StockFinderState extends Equatable {
  const StockFinderState({
    this.recent = const [],
    this.low = const [],
    this.results = const [],
    this.loading = true,
    this.failed = false,
    this.query = '',
    this.added = const [],
    this.banner,
    this.bannerUnits,
  });

  final List<StockRow> recent;
  final List<StockRow> low;
  final List<StockRow> results;
  final bool loading;
  final bool failed;
  final String query;
  final List<AddedLine> added;

  /// Product name of the last add (the undo banner), or null.
  final String? banner;
  final BigInt? bannerUnits;

  BigInt get totalUnits => added.fold(BigInt.zero, (a, e) => a + e.units);

  StockFinderState copyWith({
    List<StockRow>? recent,
    List<StockRow>? low,
    List<StockRow>? results,
    bool? loading,
    bool? failed,
    String? query,
    List<AddedLine>? added,
    String? Function()? banner,
    BigInt? Function()? bannerUnits,
  }) => StockFinderState(
    recent: recent ?? this.recent,
    low: low ?? this.low,
    results: results ?? this.results,
    loading: loading ?? this.loading,
    failed: failed ?? this.failed,
    query: query ?? this.query,
    added: added ?? this.added,
    banner: banner != null ? banner() : this.banner,
    bannerUnits: bannerUnits != null ? bannerUnits() : this.bannerUnits,
  );

  @override
  List<Object?> get props => [
    recent.map((r) => r.id).toList(),
    low.map((r) => r.id).toList(),
    results.map((r) => r.id).toList(),
    recent.map((r) => r.qty).toList(),
    low.map((r) => r.qty).toList(),
    results.map((r) => r.qty).toList(),
    loading,
    failed,
    query,
    added,
    banner,
    bannerUnits,
  ];
}

/// Add stock finder: the idle lists, the search and what was added during
/// the visit. The screen only draws it.
class StockFinderCubit extends Cubit<StockFinderState> {
  StockFinderCubit({
    required StockListStore store,
    required StockService Function() service,
    required this.shopId,
  }) : _store = store,
       _service = service,
       super(const StockFinderState()) {
    unawaited(loadIdle());
  }

  final StockListStore _store;
  final StockService Function() _service;
  final String shopId;
  int _seq = 0;
  bool _undoing = false;
  String? _bannerProduct;

  Future<void> loadIdle() async {
    final seq = ++_seq;
    try {
      final recent = await _store.recentlyAdded(shopId);
      final low = await _store.attentionPage(shopId, null, 30);
      if (isClosed || seq != _seq) return;
      emit(
        state.copyWith(
          recent: recent,
          low: low.rows,
          loading: false,
          failed: false,
        ),
      );
    } catch (_) {
      if (isClosed || seq != _seq) return;
      emit(state.copyWith(loading: false, failed: true));
    }
  }

  Future<void> onQuery(String q) async {
    final t = q.trim();
    final seq = ++_seq;
    if (t.isEmpty) {
      emit(state.copyWith(query: '', results: const []));
      return loadIdle();
    }
    try {
      final r = await _store.searchProducts(shopId, t, 30);
      if (isClosed || seq != _seq) return;
      emit(state.copyWith(query: t, results: r, failed: false, loading: false));
    } catch (_) {
      if (isClosed || seq != _seq) return;
      emit(state.copyWith(failed: true));
    }
  }

  Future<StockRow?> byCode(String code) => _store.byCode(shopId, code);

  /// The quantity now, to measure what an Update stock visit added.
  Future<BigInt?> unitsOf(String productId) async =>
      (await _store.productRow(shopId, productId))?.units;

  /// After the Update stock screen closed: records what it added.
  Future<void> afterOpen(StockRow row, BigInt? before, String name) async {
    final after = await _store.productRow(shopId, row.id);
    if (isClosed || after == null || before == null) return;
    final delta = after.units - before;
    if (delta <= BigInt.zero) return;
    final added = [...state.added];
    final i = added.indexWhere((a) => a.row.id == row.id);
    if (i == -1) {
      added.add(AddedLine(after, delta));
    } else {
      added[i] = added[i].plus(delta);
    }
    _bannerProduct = row.id;
    emit(
      state.copyWith(
        added: added,
        banner: () => name,
        bannerUnits: () => delta,
      ),
    );
    await _refreshLists();
  }

  Future<void> _refreshLists() async {
    if (state.query.isEmpty) {
      await loadIdle();
    } else {
      await onQuery(state.query);
    }
  }

  Future<void> undo() async {
    final id = _bannerProduct;
    final units = state.bannerUnits;
    if (id == null || units == null || _undoing) return;
    _undoing = true;
    try {
      await _service().remove(
        productId: id,
        shopId: shopId,
        delta: Decimal3.format(units),
        reason: 'Undo',
      );
    } catch (_) {
      return;
    } finally {
      _undoing = false;
    }
    if (isClosed) return;
    final added = [...state.added];
    final i = added.indexWhere((a) => a.row.id == id);
    if (i != -1) {
      final left = added[i].units - units;
      if (left <= BigInt.zero) {
        added.removeAt(i);
      } else {
        added[i] = AddedLine(added[i].row, left);
      }
    }
    _bannerProduct = null;
    emit(
      state.copyWith(added: added, banner: () => null, bannerUnits: () => null),
    );
    await _refreshLists();
  }

  @override
  Future<void> close() {
    _seq++;
    return super.close();
  }
}
