import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:sqflite/sqflite.dart';

import '../offline/stock_index_schema.dart';
import '../sync/appliers/applier_support.dart';
import 'fx_pricing.dart';

/// The business row's FX fields, read from the synced `business` row.
class FxBusiness {
  const FxBusiness({
    required this.id,
    required this.version,
    required this.enabled,
    required this.currency,
    required this.defaultMarginPct,
    required this.roundingStep,
    required this.roundingMode,
    required this.rate,
    required this.rateEventId,
    required this.rateConfirmedAt,
    required this.localDecimals,
    required this.timezone,
    required this.localCurrency,
    required this.json,
  });

  final String id;
  final int? version;
  final bool enabled;

  /// Pricing currency code (`USD`), null until chosen.
  final String? currency;
  final Decimal defaultMarginPct;
  final Decimal roundingStep;
  final String roundingMode;
  final Decimal? rate;
  final String? rateEventId;
  final DateTime? rateConfirmedAt;
  final int localDecimals;
  final String? timezone;
  final String? localCurrency;
  final Map<String, dynamic> json;

  FxSettings get settings => FxSettings(
    enabled: enabled,
    defaultMarginPct: defaultMarginPct,
    roundingStep: roundingStep,
    roundingMode: roundingMode,
    localDecimals: localDecimals,
  );

  static FxBusiness? fromRow(String id, int? version, Map<String, dynamic> j) {
    int decimals() {
      final v = j['fx_local_decimals'];
      return v is int ? v : int.tryParse('$v') ?? 2;
    }

    return FxBusiness(
      id: id,
      version: version,
      enabled: j['fx_enabled'] == true,
      currency: (j['fx_currency'] as String?)?.isEmpty ?? true
          ? null
          : j['fx_currency'] as String,
      defaultMarginPct:
          FxPricing.tryParse(j['fx_default_margin_pct']) ?? Decimal.zero,
      roundingStep: FxPricing.tryParse(j['fx_rounding_step']) ?? Decimal.zero,
      roundingMode: j['fx_rounding_mode'] == 'up' ? 'up' : 'nearest',
      rate: FxPricing.tryParse(j['fx_rate']),
      rateEventId: j['fx_rate_event_id'] as String?,
      rateConfirmedAt: DateTime.tryParse('${j['fx_rate_confirmed_at']}'),
      localDecimals: decimals(),
      timezone: j['timezone'] as String?,
      localCurrency: j['currency'] as String?,
      json: j,
    );
  }
}

class FxProductRow {
  const FxProductRow({
    required this.id,
    required this.name,
    required this.json,
    required this.fx,
    required this.price,
    required this.costPrice,
  });

  final String id;
  final String name;
  final Map<String, dynamic> json;
  final FxProduct fx;
  final Decimal? price;
  final Decimal? costPrice;
}

/// One product that gets a new price.
class FxChange {
  const FxChange({
    required this.id,
    required this.name,
    required this.oldPrice,
    required this.newPrice,
    required this.oldCost,
    required this.newCost,
  });

  final String id;
  final String name;
  final Decimal? oldPrice;
  final Decimal newPrice;
  final Decimal? oldCost;
  final Decimal newCost;

  Decimal get delta => newPrice - (oldPrice ?? Decimal.zero);
}

class FxPreview {
  const FxPreview({
    required this.changes,
    required this.stockValueBefore,
    required this.stockValueAfter,
  });

  final List<FxChange> changes;
  final Decimal stockValueBefore;
  final Decimal stockValueAfter;

  int get count => changes.length;
  Decimal get stockDelta => stockValueAfter - stockValueBefore;

  /// The [n] products whose price moves the most (absolute SDG).
  List<FxChange> topMovers([int n = 3]) {
    final sorted = [...changes]
      ..sort((a, b) => b.delta.abs().compareTo(a.delta.abs()));
    return sorted.take(n).toList();
  }
}

/// All local FX reads and the one reprice routine. Every method takes the
/// caller's executor (a [Transaction] inside `LocalWriter.write` or the sync
/// engine) and uses nothing else, so it runs the same from the UI isolate and
/// from the background worker.
///
/// A reprice writes `price`, `cost_price` and `fx_rate_event_id` on the local
/// row only: it never bumps `version` and never enqueues anything (the server
/// reprices on its own and re-sends the rows).
class FxLocal {
  const FxLocal();

  static const String eventEntity = 'fx_rate';
  static const String businessEntity = 'business';

  Future<FxBusiness?> loadBusiness(DatabaseExecutor db) async {
    final r = await db.query(
      'synced_entities',
      columns: ['id', 'version', 'json'],
      where: 'entity = ?',
      whereArgs: [businessEntity],
      limit: 1,
    );
    if (r.isEmpty) return null;
    return FxBusiness.fromRow(
      r.first['id'] as String,
      r.first['version'] as int?,
      decodeJsonMap(r.first['json']),
    );
  }

  Future<Map<String, FxCategory>> loadCategories(DatabaseExecutor db) async {
    final r = await db.query(
      'categories',
      columns: ['id', 'parent_id', 'json'],
    );
    final out = <String, FxCategory>{};
    for (final row in r) {
      final j = decodeJsonMap(row['json']);
      final id = row['id'] as String;
      out[id] = FxCategory(
        id: id,
        parentId: row['parent_id'] as String?,
        marginPct: FxPricing.tryParse(j['fx_margin_pct']),
        excluded: j['fx_excluded'] == true,
      );
    }
    return out;
  }

  Future<List<FxProductRow>> loadProducts(DatabaseExecutor db) async {
    final r = await db.query(
      'products',
      columns: ['id', 'name', 'category_id', 'json'],
    );
    final out = <FxProductRow>[];
    for (final row in r) {
      final j = decodeJsonMap(row['json']);
      final id = row['id'] as String;
      out.add(
        FxProductRow(
          id: id,
          name: (row['name'] as String?) ?? '',
          json: j,
          price: FxPricing.tryParse(j['price']),
          costPrice: FxPricing.tryParse(j['cost_price']),
          fx: FxProduct(
            id: id,
            categoryId: row['category_id'] as String?,
            linked: j['fx_linked'] == true,
            costForeign: FxPricing.tryParse(j['cost_foreign']),
            marginPct: FxPricing.tryParse(j['fx_margin_pct']),
          ),
        ),
      );
    }
    return out;
  }

  /// Computes (no writes) what [rate] would change. Throws
  /// [FxRateInvalidException] for an out-of-range rate. [onlyIds] limits the
  /// run to those products.
  Future<List<FxChange>> plan(
    DatabaseExecutor db,
    FxBusiness biz,
    Decimal rate, {
    FxExclusions exclusions = FxExclusions.none,
    Set<String>? onlyIds,
    List<FxProductRow>? products,
    Map<String, FxCategory>? categories,
  }) async {
    final cats = categories ?? await loadCategories(db);
    final rows = products ?? await loadProducts(db);
    final settings = biz.settings;
    final dp = settings.localDecimals;
    final byId = {for (final p in rows) p.id: p};
    final eligible = [
      for (final p in rows)
        if (onlyIds == null || onlyIds.contains(p.id)) p.fx,
    ];
    final priced = FxPricing.reprice(
      eligible,
      cats,
      settings,
      rate,
      exclusions,
    );
    final out = <FxChange>[];
    for (final e in priced.entries) {
      final row = byId[e.key]!;
      out.add(
        FxChange(
          id: row.id,
          name: row.name,
          oldPrice: row.price,
          newPrice: e.value.price,
          oldCost: row.costPrice,
          newCost: e.value.costPrice,
        ),
      );
    }
    // dp is only used to format on write
    assert(dp >= 0);
    return out;
  }

  /// Live preview for the daily prompt.
  Future<FxPreview> preview(
    DatabaseExecutor db,
    FxBusiness biz,
    Decimal rate, {
    FxExclusions exclusions = FxExclusions.none,
  }) async {
    final rows = await loadProducts(db);
    final cats = await loadCategories(db);
    final all = await plan(
      db,
      biz,
      rate,
      exclusions: exclusions,
      products: rows,
      categories: cats,
    );
    final qty = await _stockByProduct(db);
    var before = Decimal.zero;
    var after = Decimal.zero;
    final newCost = {for (final c in all) c.id: c.newCost};
    for (final p in rows) {
      final q = qty[p.id];
      if (q == null || q == Decimal.zero) continue;
      final old = p.costPrice ?? Decimal.zero;
      before += q * old;
      after += q * (newCost[p.id] ?? old);
    }
    return FxPreview(
      changes: [
        for (final c in all)
          if (c.oldPrice == null || c.oldPrice != c.newPrice) c,
      ],
      stockValueBefore: before,
      stockValueAfter: after,
    );
  }

  Future<Map<String, Decimal>> _stockByProduct(DatabaseExecutor db) async {
    final r = await db.rawQuery(
      'SELECT product_id, SUM(quantity) AS q FROM stock GROUP BY product_id',
    );
    final out = <String, Decimal>{};
    for (final row in r) {
      final q = row['q'];
      if (q is num) {
        out[row['product_id'] as String] = Decimal.parse(q.toStringAsFixed(3));
      }
    }
    return out;
  }

  /// Writes [changes] to the local product rows. No version bump, no outbox.
  Future<void> write(
    DatabaseExecutor db,
    FxBusiness biz,
    List<FxChange> changes, {
    String? eventId,
  }) async {
    if (changes.isEmpty) return;
    final dp = biz.localDecimals;
    final ids = changes.map((c) => c.id).toList();
    final batch = db.batch();
    final jsons = <String, Map<String, dynamic>>{};
    for (var i = 0; i < ids.length; i += 500) {
      final part = ids.sublist(i, i + 500 > ids.length ? ids.length : i + 500);
      final r = await db.query(
        'products',
        columns: ['id', 'json'],
        where: 'id IN (${List.filled(part.length, '?').join(',')})',
        whereArgs: part,
      );
      for (final row in r) {
        jsons[row['id'] as String] = decodeJsonMap(row['json']);
      }
    }
    for (final c in changes) {
      final j = jsons[c.id];
      if (j == null) continue;
      j['price'] = FxPricing.money(c.newPrice, dp);
      j['cost_price'] = FxPricing.money(c.newCost, dp);
      if (eventId != null) j['fx_rate_event_id'] = eventId;
      batch.update(
        'products',
        {
          'price': j['price'],
          ...ProductDerived.columnsOf(j),
          'json': jsonEncode(j),
        },
        where: 'id = ?',
        whereArgs: [c.id],
      );
    }
    await batch.commit(noResult: true);
  }

  /// Reprices the local catalog at [rate]. Returns the changed products.
  Future<List<FxChange>> repriceAll(
    DatabaseExecutor db,
    FxBusiness biz,
    Decimal rate, {
    FxExclusions exclusions = FxExclusions.none,
    Set<String>? onlyIds,
    String? eventId,
  }) async {
    final all = await plan(
      db,
      biz,
      rate,
      exclusions: exclusions,
      onlyIds: onlyIds,
    );
    await write(db, biz, all, eventId: eventId);
    return all;
  }

  /// Reprices the linked products at the business's current rate (no
  /// exclusions). Does nothing without a rate or when FX is off.
  Future<void> repriceAtCurrentRate(
    DatabaseExecutor db, {
    Set<String>? onlyIds,
  }) async {
    final biz = await loadBusiness(db);
    if (biz == null || !biz.enabled || biz.rate == null) return;
    await repriceAll(db, biz, biz.rate!, onlyIds: onlyIds);
  }

  /// Ids of the products whose category is [categoryId] or below it.
  Future<Set<String>> productsInSubtree(
    DatabaseExecutor db,
    String categoryId,
  ) async {
    final cats = await loadCategories(db);
    final rows = await loadProducts(db);
    return {
      for (final p in rows)
        if (FxPricing.chain(
          p.fx.categoryId,
          cats,
        ).any((c) => c.id == categoryId))
          p.id,
    };
  }

  /// Sets the business's current rate on the stored row. The row's version
  /// is kept: the server's own row (higher version) must still win.
  Future<void> setBusinessRate(
    DatabaseExecutor db,
    FxBusiness biz, {
    required Decimal? rate,
    required String? eventId,
    required DateTime? confirmedAt,
    bool? enabled,
  }) async {
    final j = {...biz.json};
    j['fx_rate'] = rate?.toString();
    j['fx_rate_event_id'] = eventId;
    j['fx_rate_confirmed_at'] = confirmedAt?.toUtc().toIso8601String();
    if (enabled != null) j['fx_enabled'] = enabled;
    await db.update(
      'synced_entities',
      {'json': jsonEncode(j)},
      where: 'entity = ? AND id = ?',
      whereArgs: [businessEntity, biz.id],
    );
  }

  /// Merges settings into the stored business row (version kept).
  Future<void> mergeBusiness(
    DatabaseExecutor db,
    FxBusiness biz,
    Map<String, dynamic> fields,
  ) async {
    await db.update(
      'synced_entities',
      {
        'json': jsonEncode({...biz.json, ...fields}),
      },
      where: 'entity = ? AND id = ?',
      whereArgs: [businessEntity, biz.id],
    );
  }
}

extension FxLocalPricing on FxLocal {
  /// Price and cost price for one product at the business's current rate, or
  /// null when FX is off, no rate is known, or [costForeign] is blank. The
  /// margin is [marginPct], else the nearest category's, else the shop's.
  Future<FxPrice?> priceFor(
    DatabaseExecutor db, {
    required String? costForeign,
    required String? marginPct,
    required String? categoryId,
  }) async {
    final biz = await loadBusiness(db);
    final cost = FxPricing.tryParse(costForeign);
    if (biz == null || !biz.enabled || biz.rate == null || cost == null) {
      return null;
    }
    final cats = await loadCategories(db);
    final m = FxPricing.margin(
      FxProduct(
        id: '',
        categoryId: categoryId,
        linked: true,
        costForeign: cost,
        marginPct: FxPricing.tryParse(marginPct),
      ),
      cats,
      biz.settings,
    );
    return FxPricing.price(
      costForeign: cost,
      marginPct: m.pct,
      rate: biz.rate!,
      settings: biz.settings,
    );
  }

  /// Where a product's profit % comes from, for the "Same as Phones" hint.
  Future<FxMargin?> inheritedMargin(
    DatabaseExecutor db, {
    required String? categoryId,
  }) async {
    final biz = await loadBusiness(db);
    if (biz == null) return null;
    final cats = await loadCategories(db);
    return FxPricing.margin(
      FxProduct(id: '', categoryId: categoryId, linked: true),
      cats,
      biz.settings,
    );
  }
}
