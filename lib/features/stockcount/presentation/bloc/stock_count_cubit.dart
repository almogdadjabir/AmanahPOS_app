import 'dart:async';

import 'package:amana_pos/core/paging/keyset_window.dart';
import 'package:amana_pos/core/sync/decimal3.dart';
import 'package:amana_pos/features/inventory/data/local/stock_list_store.dart';
import 'package:amana_pos/features/inventory/domain/stock_service.dart';
import 'package:amana_pos/features/shifts/presentation/shift_format.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// What the user typed for one product. Immutable: typing replaces it, and
/// only the row that watches it rebuilds. Only these live in memory; the
/// rows on screen come from paged SQL.
class CountEntry {
  const CountEntry._(this.row, this.text, this.counted, this.invalid);

  factory CountEntry(StockRow row, String text) {
    final t = normalizeAmountInput(text).trim();
    BigInt? counted;
    var invalid = false;
    if (t.isNotEmpty) {
      try {
        final v = Decimal3.parse(t);
        if (v.isNegative) {
          invalid = true;
        } else {
          counted = v;
        }
      } on FormatException {
        invalid = true;
      }
    }
    return CountEntry._(row, text, counted, invalid);
  }

  final StockRow row;
  final String text;
  final BigInt? counted;
  final bool invalid;

  /// The system quantity when the user first touched the product.
  BigInt get system => row.units;
  BigInt? get diff => counted == null ? null : counted! - system;
  bool get differs => diff != null && diff != BigInt.zero;
}

enum CountFilter { all, counted, notCounted, different }

class StockCountState extends Equatable {
  const StockCountState({
    this.filter = CountFilter.all,
    this.query = '',
    this.listVersion = 0,
    this.counted = 0,
    this.changing = 0,
    this.invalid = 0,
    this.saving = false,
    this.applying = false,
    this.message,
  });

  final CountFilter filter;
  final String query;

  /// Bumped when the rows of the list change (not when a count is typed).
  final int listVersion;
  final int counted;
  final int changing;
  final int invalid;
  final bool saving;
  final bool applying;
  final String? message;

  bool get dirty => counted > 0 || invalid > 0;
  bool get anyInvalid => invalid > 0;

  /// Lists that come from the typed entries, not from SQL.
  bool get fromEntries =>
      filter == CountFilter.counted || filter == CountFilter.different;

  StockCountState copyWith({
    CountFilter? filter,
    String? query,
    int? listVersion,
    int? counted,
    int? changing,
    int? invalid,
    bool? saving,
    bool? applying,
    String? Function()? message,
  }) => StockCountState(
    filter: filter ?? this.filter,
    query: query ?? this.query,
    listVersion: listVersion ?? this.listVersion,
    counted: counted ?? this.counted,
    changing: changing ?? this.changing,
    invalid: invalid ?? this.invalid,
    saving: saving ?? this.saving,
    applying: applying ?? this.applying,
    message: message != null ? message() : this.message,
  );

  @override
  List<Object?> get props => [
    filter,
    query,
    listVersion,
    counted,
    changing,
    invalid,
    saving,
    applying,
    message,
  ];
}

class _Watch {
  _Watch(this.notifier);

  final ValueNotifier<CountEntry?> notifier;
  int refs = 1;
}

/// The stock count: the typed entries, the filter and search, and the paged
/// list. Typing a count updates one entry notifier (that row rebuilds) and
/// the totals; the list itself is not rebuilt.
class StockCountCubit extends Cubit<StockCountState> {
  StockCountCubit({
    required StockListStore store,
    required StockService Function() service,
    required this.shopId,
  }) : _store = store,
       _service = service,
       super(const StockCountState()) {
    _build();
  }

  final StockListStore _store;
  final StockService Function() _service;
  final String shopId;

  final _entries = <String, CountEntry>{};
  final _watches = <String, _Watch>{};
  KeysetWindow<StockRow>? _window;
  int _counted = 0;
  int _invalid = 0;
  int _changing = 0;

  // ---- window accessors ----

  bool get windowReady => _window?.ready ?? false;
  bool get hasWindow => _window != null;
  bool get windowEmpty => _window?.isEmpty ?? false;
  int get windowCount => _window?.itemCount ?? 0;
  StockRow? windowItem(int i) => _window?.itemAt(i);

  CountEntry? entry(String id) => _entries[id];

  /// Entries that pass the filter and search, by name (the "Counted" and
  /// "Different" lists).
  List<CountEntry> get entryList {
    final q = state.query.toLowerCase();
    final f = state.filter;
    final list =
        _entries.values.where((e) {
          if (f == CountFilter.counted && e.counted == null) return false;
          if (f == CountFilter.different && !e.differs) return false;
          if (q.isEmpty) return true;
          final p = e.row.product;
          return (p.name ?? '').toLowerCase().contains(q) ||
              (p.sku ?? '').toLowerCase().startsWith(q) ||
              (p.barcode ?? '').toLowerCase().startsWith(q);
        }).toList()..sort(
          (a, b) => (a.row.product.name ?? '').toLowerCase().compareTo(
            (b.row.product.name ?? '').toLowerCase(),
          ),
        );
    return list;
  }

  List<CountEntry> get differing =>
      _entries.values.where((e) => e.differs).toList();

  // ---- per row notifiers ----

  /// The live entry of [id]. Call [release] when the row goes away.
  ValueListenable<CountEntry?> watch(String id) {
    final w = _watches[id];
    if (w != null) {
      w.refs++;
      return w.notifier;
    }
    final n = ValueNotifier<CountEntry?>(_entries[id]);
    _watches[id] = _Watch(n);
    return n;
  }

  void release(String id) {
    final w = _watches[id];
    if (w == null) return;
    if (--w.refs <= 0) {
      _watches.remove(id);
      w.notifier.dispose();
    }
  }

  // ---- filter, search ----

  void setFilter(CountFilter f) {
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

  void _build() {
    _window?.close();
    _window = null;
    if (state.fromEntries) {
      _bumpList();
      return;
    }
    final q = state.query;
    final skipCounted = state.filter == CountFilter.notCounted;
    PageFetch<StockRow> inner = q.isEmpty
        ? (a, l) => _store.productsPage(shopId, a, l)
        : (a, l) => _store.productSearchPage(shopId, q, a, l);
    // "Not counted" skips what was typed, in Dart (no huge IN list): a page
    // keeps reading until it is full.
    final base = inner;
    if (skipCounted) {
      inner = (a, l) async {
        final out = <StockRow>[];
        Object? anchor = a;
        var end = false;
        var guard = 0;
        while (out.length < l && !end && guard++ < 200) {
          final r = await base(anchor, l);
          for (final row in r.rows) {
            if (_entries[row.id]?.counted == null) out.add(row);
          }
          anchor = r.next;
          end = r.end;
        }
        return PageResult(out, anchor, end: end);
      };
    }
    final w = KeysetWindow<StockRow>(
      fetch: inner,
      onChanged: () {
        if (!isClosed) _bumpList();
      },
    );
    _window = w;
    unawaited(w.loadFirst());
    _bumpList();
  }

  void _bumpList() => emit(state.copyWith(listVersion: state.listVersion + 1));

  // ---- typing ----

  void _tally(CountEntry? e, int sign) {
    if (e == null) return;
    if (e.counted != null) _counted += sign;
    if (e.invalid) _invalid += sign;
    if (e.differs) _changing += sign;
  }

  bool _inList(CountEntry? e) {
    if (e == null) return false;
    return switch (state.filter) {
      CountFilter.counted => e.counted != null,
      CountFilter.different => e.differs,
      _ => true,
    };
  }

  void _put(String id, CountEntry? e) {
    final old = _entries[id];
    _tally(old, -1);
    if (e == null) {
      _entries.remove(id);
    } else {
      _entries[id] = e;
    }
    _tally(e, 1);
    final w = _watches[id];
    if (w != null) w.notifier.value = e;
    emit(
      state.copyWith(
        counted: _counted,
        invalid: _invalid,
        changing: _changing,
        listVersion: state.fromEntries && _inList(old) != _inList(e)
            ? state.listVersion + 1
            : null,
        message: () => null,
      ),
    );
  }

  /// The user typed [text] as the count of [row].
  void typed(StockRow row, String text) {
    final e = CountEntry(row, text);
    final empty = text.trim().isEmpty && e.counted == null && !e.invalid;
    _put(row.id, empty ? null : e);
  }

  /// A scan or Enter on an exact code counts one more of that product.
  /// [errorText] is shown when the lookup fails.
  Future<void> submitCode(String q, {required String errorText}) async {
    final code = q.trim();
    if (code.isEmpty) return;
    try {
      final hit = await _store.byCode(shopId, code);
      if (isClosed) return;
      if (hit == null) {
        setQuery(code);
        return;
      }
      final e = _entries[hit.id];
      if (e == null) {
        _put(hit.id, CountEntry(hit, '1'));
      } else {
        final next = (e.counted ?? BigInt.zero) + BigInt.from(1000);
        _put(hit.id, CountEntry(e.row, Decimal3.format(next)));
      }
      // Back to the full list, where the counted row is.
      emit(state.copyWith(query: '', message: () => null));
      _build();
    } catch (_) {
      if (isClosed) return;
      emit(state.copyWith(message: () => errorText));
    }
  }

  // ---- apply ----

  void setApplying(bool v) {
    if (isClosed) return;
    emit(state.copyWith(applying: v));
  }

  /// Writes every count in one go. Null on failure ([errorText] is shown).
  Future<CountOutcome?> save({required String errorText}) async {
    emit(state.copyWith(saving: true, message: () => null));
    try {
      final out = await _service().applyCount(
        shopId: shopId,
        lines: [
          for (final e in _entries.values)
            if (e.counted != null)
              CountLine(
                productId: e.row.id,
                counted: e.counted!,
                expected: e.system,
              ),
        ],
      );
      if (!isClosed) emit(state.copyWith(saving: false));
      return out;
    } catch (_) {
      if (!isClosed) {
        emit(state.copyWith(saving: false, message: () => errorText));
      }
      return null;
    }
  }

  @override
  Future<void> close() {
    _window?.close();
    for (final w in _watches.values) {
      w.notifier.dispose();
    }
    _watches.clear();
    return super.close();
  }
}
