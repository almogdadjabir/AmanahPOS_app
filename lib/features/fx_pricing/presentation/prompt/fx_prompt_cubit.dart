import 'dart:async';

import 'package:amana_pos/core/fx/fx_inputs.dart';
import 'package:amana_pos/core/fx/fx_local.dart';
import 'package:amana_pos/core/fx/fx_models.dart';
import 'package:amana_pos/core/fx/fx_pricing.dart';
import 'package:amana_pos/core/fx/fx_service.dart';
import 'package:amana_pos/core/sync/appliers/applier_support.dart';
import 'package:amana_pos/core/sync/local_writer.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'fx_format.dart';

/// A category row of the "Leave out" picker.
class FxPickCategory {
  const FxPickCategory({
    required this.id,
    required this.name,
    required this.productCount,
    required this.neverFollows,
  });

  final String id;
  final String name;
  final int productCount;

  /// The category's permanent "Don't follow the rate" switch is on.
  final bool neverFollows;
}

/// A product row of the "Leave out" picker.
class FxPickProduct {
  const FxPickProduct({required this.id, required this.name});
  final String id;
  final String name;
}

/// Where the "Leave out" screen reads its lists from.
abstract class FxPickerSource {
  Future<List<FxPickCategory>> categories();

  /// Products that follow the rate (the only ones a rate can move).
  Future<List<FxPickProduct>> products();
}

class LocalFxPickerSource implements FxPickerSource {
  LocalFxPickerSource(this._writer);

  final LocalWriter _writer;

  @override
  Future<List<FxPickCategory>> categories() => _writer.read((db) async {
    final cats = await db.query('categories', columns: ['id', 'name', 'json']);
    final counts = await db.rawQuery(
      'SELECT category_id, COUNT(*) AS n FROM products '
      'WHERE is_active = 1 GROUP BY category_id',
    );
    final n = {
      for (final c in counts) c['category_id'] as String?: c['n'] as int,
    };
    final out = <FxPickCategory>[];
    for (final c in cats) {
      final j = decodeJsonMap(c['json']);
      if (j['is_active'] == false) continue;
      final id = c['id'] as String;
      out.add(
        FxPickCategory(
          id: id,
          name: (c['name'] as String?) ?? '',
          productCount: n[id] ?? 0,
          neverFollows: j['fx_excluded'] == true,
        ),
      );
    }
    out.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return out;
  });

  @override
  Future<List<FxPickProduct>> products() => _writer.read((db) async {
    final rows = await const FxLocal().loadProducts(db);
    final out = [
      for (final p in rows)
        if (p.fx.linked &&
            p.fx.costForeign != null &&
            p.json['is_active'] != false)
          FxPickProduct(id: p.id, name: p.name),
    ];
    out.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return out;
  });
}

class FxPromptState {
  const FxPromptState({
    this.loaded = false,
    this.show = false,
    this.currency,
    this.currencyNameEn,
    this.currencyNameAr,
    this.localCurrency,
    this.lastRate,
    this.lastConfirmedYesterday = false,
    this.lastConfirmedAt,
    this.rateText = '',
    this.rate,
    this.preview,
    this.invalid = false,
    this.previewing = false,
    this.applying = false,
    this.exclusions = FxExclusions.none,
    this.manual = false,
  });

  final bool loaded;

  /// Opened by the owner from Settings (any time, any number of times a
  /// day), not by the daily prompt: "Not now" becomes a plain cancel.
  final bool manual;
  final bool show;
  final String? currency;
  final String? currencyNameEn;
  final String? currencyNameAr;
  final String? localCurrency;
  final Decimal? lastRate;
  final bool lastConfirmedYesterday;
  final DateTime? lastConfirmedAt;
  final String rateText;

  /// The typed rate when it is a valid number above 0.
  final Decimal? rate;
  final FxPreview? preview;

  /// The typed rate gives a price the server would refuse.
  final bool invalid;
  final bool previewing;
  final bool applying;
  final FxExclusions exclusions;

  int get leftOut =>
      exclusions.productIds.length + exclusions.categoryIds.length;

  bool get canApply =>
      rate != null && !invalid && preview != null && !previewing && !applying;

  /// Percent change from the last rate, or null with no last rate.
  Decimal? get changeFraction {
    final r = rate;
    final l = lastRate;
    if (r == null || l == null || l == Decimal.zero) return null;
    return ((r - l) / l).toDecimal(scaleOnInfinitePrecision: 6);
  }

  FxPromptState copyWith({
    bool? loaded,
    bool? show,
    String? rateText,
    Object? rate = _keep,
    Object? preview = _keep,
    bool? invalid,
    bool? previewing,
    bool? applying,
    FxExclusions? exclusions,
  }) => FxPromptState(
    loaded: loaded ?? this.loaded,
    show: show ?? this.show,
    currency: currency,
    currencyNameEn: currencyNameEn,
    currencyNameAr: currencyNameAr,
    localCurrency: localCurrency,
    lastRate: lastRate,
    lastConfirmedYesterday: lastConfirmedYesterday,
    lastConfirmedAt: lastConfirmedAt,
    rateText: rateText ?? this.rateText,
    rate: identical(rate, _keep) ? this.rate : rate as Decimal?,
    preview: identical(preview, _keep) ? this.preview : preview as FxPreview?,
    invalid: invalid ?? this.invalid,
    previewing: previewing ?? this.previewing,
    applying: applying ?? this.applying,
    exclusions: exclusions ?? this.exclusions,
    manual: manual,
  );

  FxPromptState withInfo({
    required bool show,
    required String? currency,
    required String? nameEn,
    required String? nameAr,
    required String? localCurrency,
    required Decimal? lastRate,
    required bool yesterday,
    required DateTime? confirmedAt,
    bool manual = false,
  }) => FxPromptState(
    manual: manual,
    loaded: true,
    show: show,
    currency: currency,
    currencyNameEn: nameEn,
    currencyNameAr: nameAr,
    localCurrency: localCurrency,
    lastRate: lastRate,
    lastConfirmedYesterday: yesterday,
    lastConfirmedAt: confirmedAt,
    rateText: lastRate == null ? '' : FxFormat.money(lastRate),
    rate: lastRate,
  );
}

const Object _keep = Object();

/// The daily rate prompt: loads whether to show it, previews a typed rate and
/// applies it through [FxService] (one local write, one outbox entry).
class FxPromptCubit extends Cubit<FxPromptState> {
  FxPromptCubit({
    required FxService service,
    required BusinessClock clock,
    this.debounce = const Duration(milliseconds: 250),
  }) : _service = service,
       _clock = clock,
       super(const FxPromptState());

  final FxService _service;
  final BusinessClock _clock;
  final Duration debounce;
  Timer? _timer;
  int _gen = 0;

  /// [manual]: the owner asked for the sheet (Settings): it opens whether or
  /// not a rate is already known today, so the rate can change as often as the
  /// market does.
  Future<void> load({bool manual = false}) async {
    final info = await _service.promptInfo();
    final biz = await _service.business();
    final currencies = await _service.currencies();
    FxCurrency? cur;
    for (final c in currencies) {
      if (c.code == info.currency) cur = c;
    }
    final at = biz?.rateConfirmedAt;
    final yesterday =
        at != null && _clock.today().daysSince(_clock.dayOf(at)) == 1;
    if (isClosed) return;
    emit(
      state.withInfo(
        show: manual || info.show,
        manual: manual,
        currency: info.currency,
        nameEn: cur?.nameEn,
        nameAr: cur?.nameAr,
        localCurrency: info.localCurrency,
        lastRate: info.lastRate,
        yesterday: yesterday,
        confirmedAt: at,
      ),
    );
    if ((manual || info.show) && info.lastRate != null) _runPreview();
  }

  void onRateText(String text) {
    final plain = FxFormat.plain(text);
    Decimal? rate;
    try {
      rate = FxInputs.rate(plain);
    } catch (_) {
      rate = null;
    }
    _timer?.cancel();
    _gen++;
    emit(
      state.copyWith(
        rateText: text,
        rate: rate,
        preview: null,
        invalid: false,
        previewing: rate != null,
      ),
    );
    if (rate != null) _timer = Timer(debounce, _runPreview);
  }

  void setExclusions(FxExclusions ex) {
    emit(state.copyWith(exclusions: ex, preview: null, previewing: true));
    _runPreview();
  }

  Future<void> _runPreview() async {
    final rate = state.rate;
    if (rate == null) return;
    final gen = ++_gen;
    emit(state.copyWith(previewing: true));
    try {
      final p = await _service.preview(rate, exclusions: state.exclusions);
      if (isClosed || gen != _gen) return;
      emit(state.copyWith(preview: p, invalid: false, previewing: false));
    } on FxRateInvalidException {
      if (isClosed || gen != _gen) return;
      emit(state.copyWith(preview: null, invalid: true, previewing: false));
    }
  }

  /// Applies the rate. Returns how many products were repriced, or null when
  /// nothing was applied (bad rate: [FxPromptState.invalid] is set).
  Future<int?> apply() async {
    final rate = state.rate;
    if (rate == null || !state.canApply) return null;
    emit(state.copyWith(applying: true));
    try {
      final r = await _service.confirmRate(rate, exclusions: state.exclusions);
      if (!isClosed) emit(state.copyWith(applying: false, show: false));
      return r.repriced;
    } on FxRateInvalidException {
      if (!isClosed) {
        emit(state.copyWith(applying: false, invalid: true, preview: null));
      }
      return null;
    } catch (_) {
      if (!isClosed) emit(state.copyWith(applying: false));
      rethrow;
    }
  }

  Future<void> notNow() async {
    await _service.notNow();
    if (!isClosed) emit(state.copyWith(show: false));
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
