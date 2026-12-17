import 'dart:async';

import 'package:amana_pos/features/inventory/data/local/expiry_report_store.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum ExpiryReportStatus { loading, ready, failed }

class ExpiryReportState extends Equatable {
  const ExpiryReportState({
    this.range = ExpiryRange.month,
    this.status = ExpiryReportStatus.loading,
    this.data = 0,
    this.scrub,
  });

  final ExpiryRange range;
  final ExpiryReportStatus status;

  /// Bumped whenever the report numbers were replaced.
  final int data;

  /// The bar under the finger, or null.
  final int? scrub;

  ExpiryReportState copyWith({
    ExpiryRange? range,
    ExpiryReportStatus? status,
    int? data,
    int? Function()? scrub,
  }) => ExpiryReportState(
    range: range ?? this.range,
    status: status ?? this.status,
    data: data ?? this.data,
    scrub: scrub != null ? scrub() : this.scrub,
  );

  @override
  List<Object?> get props => [range, status, data, scrub];
}

/// A line of "Do first".
enum ExpiryTipKind { removeExpired, wontSell }

class ExpiryTip {
  const ExpiryTip.removeExpired({
    required this.batches,
    required this.units,
    required this.cost,
  }) : kind = ExpiryTipKind.removeExpired,
       forecast = null;

  const ExpiryTip.wontSell(ForecastRow row)
    : kind = ExpiryTipKind.wontSell,
      forecast = row,
      batches = 0,
      units = 0,
      cost = 0;

  final ExpiryTipKind kind;
  final int batches;
  final double units;
  final double cost;
  final ForecastRow? forecast;
}

/// Everything the Expiry report screen shows. Each number is one indexed SQL
/// answer ([ExpiryReportStore]); the cubit never holds batch lists beyond the
/// ~20 forecast rows and the few batches of the scrubbed bar.
class ExpiryReportCubit extends Cubit<ExpiryReportState> {
  ExpiryReportCubit({
    required ExpiryReportStore store,
    required String? shopId,
    required this.byCost,
    Stream<Set<String>>? changes,
    this.refreshDebounce = const Duration(milliseconds: 400),
  }) : _store = store,
       _shopId = shopId,
       super(const ExpiryReportState()) {
    _sub = changes?.listen(_onChange);
    unawaited(load());
  }

  static const _tables = {'expiry_batches', 'products', 'sales'};

  final ExpiryReportStore _store;
  final bool byCost;
  final Duration refreshDebounce;
  String? _shopId;
  StreamSubscription<Set<String>>? _sub;
  Timer? _timer;
  int _seq = 0;

  ExpiryChartData? _chart;
  ExpiryHeadline _headline = const ExpiryHeadline();
  List<ExpiryCategoryRow> _categories = const [];
  List<ForecastRow> _forecast = const [];
  BatchCounts _counts = const BatchCounts();

  ExpiryChartData? get chart => _chart;
  ExpiryHeadline get headline => _headline;
  List<ExpiryCategoryRow> get categories => _categories;
  List<ForecastRow> get forecast => _forecast;
  BatchCounts get counts => _counts;

  /// Cost (or units) expiring from today to the end of the range.
  double get ahead {
    final c = _chart;
    if (c == null) return 0;
    return c.buckets
        .skip(c.range.todayBucket)
        .fold(0, (a, b) => a + (byCost ? b.cost : b.units));
  }

  ExpiryReportStore get store => _store;

  /// Units or cost expiring from today to the end of the range that sit
  /// outside the listed categories (already-expired stock is not counted:
  /// it has its own figure).
  double get otherCategories {
    if (_chart == null) return 0;
    final total = ahead;
    final listed = _categories.fold<double>(
      0,
      (a, r) => a + (byCost ? r.cost : r.units),
    );
    final rest = total - listed;
    return rest > 0.0001 ? rest : 0;
  }

  /// "Do first": expired batches, then every product that will not sell out
  /// in time (largest loss first).
  List<ExpiryTip> get tips {
    final out = <ExpiryTip>[];
    final h = _headline;
    if (h.expiredBatches > 0) {
      out.add(
        ExpiryTip.removeExpired(
          batches: h.expiredBatches,
          units: h.expiredUnits,
          cost: h.expiredCost,
        ),
      );
    }
    final lost =
        _perProduct(_forecast).where((f) => f.willExpire > 0.0001).toList()
          ..sort((a, b) => b.willExpire.compareTo(a.willExpire));
    for (final f in lost) {
      out.add(ExpiryTip.wontSell(f));
    }
    return out;
  }

  /// The forecast is per batch; a person acts on a product. Quantities add up
  /// and the soonest batch (the first in the list) gives the days left.
  static Iterable<ForecastRow> _perProduct(List<ForecastRow> batches) {
    final out = <String, ForecastRow>{};
    for (final f in batches) {
      final key = f.batch.product.id ?? f.batch.id;
      final first = out[key];
      out[key] = first == null
          ? f
          : ForecastRow(
              batch: ExpiryBatchRow(
                id: first.batch.id,
                product: first.batch.product,
                shopId: first.batch.shopId,
                expiryDate: first.batch.expiryDate,
                qty: first.qty + f.qty,
                unitCost: first.batch.unitCost,
              ),
              daysLeft: first.daysLeft,
              perDay: first.perDay,
              willSell: first.willSell + f.willSell,
            );
    }
    return out.values;
  }

  void _onChange(Set<String> tables) {
    if (tables.intersection(_tables).isEmpty) return;
    _timer?.cancel();
    _timer = Timer(refreshDebounce, () {
      if (!isClosed) unawaited(load());
    });
  }

  void setShop(String? shopId) {
    if (shopId == _shopId) return;
    _shopId = shopId;
    unawaited(load());
  }

  void setRange(ExpiryRange r) {
    if (r == state.range) return;
    emit(state.copyWith(range: r, scrub: () => null));
    unawaited(load());
  }

  /// Reads every number again. The old numbers stay on screen meanwhile.
  Future<void> load() async {
    final shop = _shopId;
    if (shop == null) {
      emit(
        state.copyWith(status: ExpiryReportStatus.ready, data: state.data + 1),
      );
      return;
    }
    final seq = ++_seq;
    final range = state.range;
    try {
      final r = await Future.wait<Object?>([
        _store.chart(shop, range),
        _store.headline(shop),
        _store.categories(shop, range, byCost: byCost),
        _store.forecast(shop, range),
        _store.counts(shop),
      ]);
      if (isClosed || seq != _seq) return;
      _chart = r[0] as ExpiryChartData;
      _headline = r[1] as ExpiryHeadline;
      _categories = r[2] as List<ExpiryCategoryRow>;
      _forecast = r[3] as List<ForecastRow>;
      _counts = r[4] as BatchCounts;
      emit(
        state.copyWith(status: ExpiryReportStatus.ready, data: state.data + 1),
      );
    } catch (_) {
      if (isClosed || seq != _seq) return;
      // Keep what is shown; only a first load can fail visibly.
      if (_chart == null) {
        emit(state.copyWith(status: ExpiryReportStatus.failed));
      }
    }
  }

  /// Finger on bar [bucket] (null: finger lifted).
  void scrubTo(int? bucket) {
    if (bucket == state.scrub) return;
    emit(state.copyWith(scrub: () => bucket));
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    await _sub?.cancel();
    return super.close();
  }
}
