import 'package:decimal/decimal.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../permissions/app_permissions.dart';
import '../sync/appliers/applier_support.dart';
import '../sync/appliers/business_applier.dart';
import '../sync/appliers/fx_rate_applier.dart';
import '../sync/appliers/synced_entities_store.dart';
import '../sync/catalog_support.dart';
import '../sync/local_writer.dart';
import '../time/business_clock.dart';
import 'fx_inputs.dart';
import 'fx_local.dart';
import 'fx_models.dart';
import 'fx_pricing.dart';

/// "Not now" is per device per business day.
abstract class FxNotNowStore {
  Future<String?> read();
  Future<void> write(String value);
}

class PrefsFxNotNowStore implements FxNotNowStore {
  const PrefsFxNotNowStore();
  static const _key = 'fx_not_now';

  @override
  Future<String?> read() async =>
      (await SharedPreferences.getInstance()).getString(_key);

  @override
  Future<void> write(String value) async =>
      (await SharedPreferences.getInstance()).setString(_key, value);
}

/// The one place the UI talks to for dollar pricing: the daily rate prompt,
/// the settings, the rate history. Offline-first: Apply changes the local
/// catalog in ONE write and queues ONE `fx_rate.confirm` mutation; it never
/// queues per-product updates and never bumps a product version.
class FxService {
  FxService({
    required LocalWriter writer,
    required CatalogActor Function() actor,
    required BusinessClock clock,
    required Future<String> Function() deviceId,
    FxNotNowStore notNow = const PrefsFxNotNowStore(),
    FxLocal fx = const FxLocal(),
    DateTime Function()? now,
    Uuid? uuid,
  }) : _writer = writer,
       _actor = actor,
       _clock = clock,
       _deviceId = deviceId,
       _notNow = notNow,
       _fx = fx,
       _now = now ?? DateTime.now,
       _uuid = uuid ?? const Uuid();

  final LocalWriter _writer;
  final CatalogActor Function() _actor;
  final BusinessClock _clock;
  final Future<String> Function() _deviceId;
  final FxNotNowStore _notNow;
  final FxLocal _fx;
  final DateTime Function() _now;
  final Uuid _uuid;

  static const Set<String> tables = {'synced_entities', 'products'};

  bool get _canConfirm {
    final r = _actor().role;
    return r == AppUserRole.owner || r == AppUserRole.manager;
  }

  Future<FxBusiness?> business() => _writer.read(_fx.loadBusiness);

  /// Dollar pricing is on for this business (what the product and category
  /// forms check before they show any of it).
  Future<bool> isEnabled() async => (await business())?.enabled ?? false;

  // ----------------------------------------------------------- prompt

  /// Owner / manager only; the business has it on; no rate known to this
  /// device has an effective time today (business zone); and "Not now" was
  /// not tapped on this device today.
  Future<FxPromptInfo> promptInfo() async {
    final biz = await business();
    if (biz == null) {
      return const FxPromptInfo(
        show: false,
        lastRate: null,
        currency: null,
        localCurrency: null,
        localDecimals: 2,
      );
    }
    var show = _canConfirm && biz.enabled && biz.currency != null;
    if (show) {
      final today = _clock.today().iso;
      if (await _notNow.read() == '${biz.id}|$today') {
        show = false;
      } else if (_knowsRateOn(biz, await history(), today)) {
        show = false;
      }
    }
    return FxPromptInfo(
      show: show,
      lastRate: biz.rate,
      currency: biz.currency,
      localCurrency: biz.localCurrency,
      localDecimals: biz.localDecimals,
    );
  }

  bool _knowsRateOn(FxBusiness biz, List<FxRateEvent> events, String today) {
    bool isToday(DateTime? t) => t != null && _clock.dayOf(t).iso == today;
    if (isToday(biz.rateConfirmedAt)) return true;
    return events.any((e) => e.status != 'rejected' && isToday(e.effectiveAt));
  }

  Future<void> notNow() async {
    final biz = await business();
    if (biz == null) return;
    await _notNow.write('${biz.id}|${_clock.today().iso}');
  }

  Future<FxPreview> preview(
    Decimal rate, {
    FxExclusions exclusions = FxExclusions.none,
  }) async {
    final biz = await business();
    if (biz == null) throw const CatalogValidationException('No business');
    return _writer.read(
      (db) => _fx.preview(db, biz, rate, exclusions: exclusions),
    );
  }

  /// Apply: one local transaction. Throws [FxRateInvalidException] (nothing
  /// written) when a price would exceed 9,999,999,999.99.
  Future<FxApplyResult> confirmRate(
    Decimal rate, {
    FxExclusions exclusions = FxExclusions.none,
  }) async {
    if (!_canConfirm) {
      throw const CatalogValidationException(
        'Only owners and managers can confirm the rate',
      );
    }
    if (rate <= Decimal.zero) {
      throw const CatalogValidationException('Rate must be above 0');
    }
    final now = _now().toUtc();
    final id = _uuid.v4();
    final device = await _deviceId();
    return _writer.write(
      tables: tables,
      body: (scope) async {
        final txn = scope.txn;
        final biz = await _fx.loadBusiness(txn);
        if (biz == null || !biz.enabled || biz.currency == null) {
          throw const CatalogValidationException(
            'Dollar pricing is not turned on',
          );
        }
        final changes = await _fx.plan(txn, biz, rate, exclusions: exclusions);
        await _fx.write(txn, biz, changes, eventId: id);
        await _fx.setBusinessRate(
          txn,
          biz,
          rate: rate,
          eventId: id,
          confirmedAt: now,
        );
        final iso = now.toIso8601String();
        final excludedProducts = exclusions.productIds.toList()..sort();
        final excludedCategories = exclusions.categoryIds.toList()..sort();
        await const SyncedEntitiesStore()
            .upsert(txn, FxLocal.eventEntity, id, null, {
              'id': id,
              'pricing_currency': biz.currency,
              'local_currency': biz.localCurrency,
              'rate': rate.toString(),
              'confirmed_at': iso,
              'effective_at': iso,
              'confirmed_by': userOfScope(scope.scope),
              'device_id': device,
              'excluded_product_ids': excludedProducts,
              'excluded_category_ids': excludedCategories,
              'status': 'pending',
              'reason': null,
              'products_repriced': changes.length,
              'created_at': iso,
              'local': true,
            });
        await scope.enqueue(
          entity: FxLocal.eventEntity,
          op: 'confirm',
          entityId: id,
          occurredAt: now,
          payload: {
            'rate': rate.toString(),
            'pricing_currency': biz.currency,
            'confirmed_at': iso,
            'excluded_product_ids': excludedProducts,
            'excluded_category_ids': excludedCategories,
          },
        );
        return FxApplyResult(eventId: id, repriced: changes.length);
      },
    );
  }

  /// The user id part of a `userId|tenantId` scope.
  static String? userOfScope(String? scope) => scope?.split('|').first;

  // --------------------------------------------------------- settings

  /// Owner only. Saved locally at once and sent as `business.update`; a
  /// refusal by a business rule comes back later as a notice
  /// ([takeSettingsNotice]) and the server re-sends the true business row.
  Future<void> saveSettings(FxSettingsInput input) async {
    if (_actor().role != AppUserRole.owner) {
      throw const CatalogValidationException(
        'Only the owner can change dollar pricing',
      );
    }
    final margin = FxInputs.margin(input.defaultMarginPct) ?? '0';
    final step = FxInputs.step(input.roundingStep);
    final mode = input.roundingMode == 'up' ? 'up' : 'nearest';
    final currency = input.currency?.trim().toUpperCase();
    if (input.enabled && (currency == null || currency.isEmpty)) {
      throw const CatalogValidationException('Choose a currency');
    }
    final now = _now().toUtc();
    await _writer.write(
      tables: tables,
      body: (scope) async {
        final txn = scope.txn;
        final biz = await _fx.loadBusiness(txn);
        if (biz == null) {
          throw const CatalogValidationException('Business not found');
        }
        final wanted = <String, dynamic>{
          'fx_enabled': input.enabled,
          if (currency != null && currency.isNotEmpty) 'fx_currency': currency,
          'fx_default_margin_pct': margin,
          'fx_rounding_step': step,
          'fx_rounding_mode': mode,
        };
        final payload = <String, dynamic>{};
        wanted.forEach((k, v) {
          final cur = biz.json[k];
          final same = switch (k) {
            'fx_default_margin_pct' || 'fx_rounding_step' =>
              FxPricing.tryParse(cur) == FxPricing.tryParse(v),
            _ => cur == v,
          };
          if (!same) payload[k] = v;
        });
        if (payload.isEmpty) return;
        await _fx.mergeBusiness(txn, biz, payload);
        final affectsPrices =
            payload.containsKey('fx_default_margin_pct') ||
            payload.containsKey('fx_rounding_step') ||
            payload.containsKey('fx_rounding_mode');
        // Off keeps every price. Back on reprices nothing until the next
        // confirmed rate. A margin or rounding change while on reprices the
        // linked products at the current rate.
        if (affectsPrices && biz.enabled && input.enabled) {
          await _fx.repriceAtCurrentRate(txn);
        }
        await scope.enqueue(
          entity: 'business',
          op: 'update',
          entityId: biz.id,
          occurredAt: now,
          baseVersion: biz.version,
          payload: payload,
        );
      },
    );
  }

  /// The last refused setting (a server warning), shown once.
  Future<String?> takeSettingsNotice() async {
    final rows = await _writer.read(
      (db) => db.query(
        'synced_entities',
        columns: ['json'],
        where: 'entity = ? AND id = ?',
        whereArgs: [BusinessApplier.fxNoticeEntity, BusinessApplier.fxNoticeId],
        limit: 1,
      ),
    );
    if (rows.isEmpty) return null;
    final code = decodeJsonMap(rows.first['json'])['code'] as String?;
    await _writer.write(
      tables: tables,
      body: (scope) => const SyncedEntitiesStore().delete(
        scope.txn,
        BusinessApplier.fxNoticeEntity,
        BusinessApplier.fxNoticeId,
      ),
    );
    return code;
  }

  /// The last conflict from a confirm that came back superseded or
  /// rejected (prices are already corrected), or null.
  Future<FxRateNotice?> rateNotice() async {
    final rows = await _writer.read(
      (db) => db.query(
        'synced_entities',
        columns: ['json'],
        where: 'entity = ? AND id = ?',
        whereArgs: [FxRateApplier.noticeEntity, FxRateApplier.noticeId],
        limit: 1,
      ),
    );
    if (rows.isEmpty) return null;
    final j = decodeJsonMap(rows.first['json']);
    return FxRateNotice(
      superseded: j['kind'] == 'superseded',
      reason: j['reason'] as String?,
      rate: FxPricing.tryParse(j['rate']),
    );
  }

  Future<void> dismissRateNotice() => _writer.write(
    tables: tables,
    body: (scope) => const SyncedEntitiesStore().delete(
      scope.txn,
      FxRateApplier.noticeEntity,
      FxRateApplier.noticeId,
    ),
  );

  // ---------------------------------------------------------- history

  /// Newest first. Owner/manager devices only receive rows; a device that has
  /// confirmed offline also shows its own pending ones.
  Future<List<FxRateEvent>> history() => _writer.read((db) async {
    final rows = await db.query(
      'synced_entities',
      columns: ['json'],
      where: 'entity = ?',
      whereArgs: [FxLocal.eventEntity],
    );
    final users = await db.query(
      'synced_entities',
      columns: ['id', 'json'],
      where: 'entity = ?',
      whereArgs: ['user'],
    );
    final names = {
      for (final u in users)
        u['id'] as String:
            ((decodeJsonMap(u['json']))['full_name'] ??
                    (decodeJsonMap(u['json']))['name'] ??
                    '')
                as String,
    };
    final out = <FxRateEvent>[];
    for (final r in rows) {
      final j = decodeJsonMap(r['json']);
      final e = FxRateEvent.fromJson(j, userName: names[j['confirmed_by']]);
      if (e != null) out.add(e);
    }
    out.sort((a, b) => b.effectiveAt.compareTo(a.effectiveAt));
    return out;
  });

  Future<List<FxCurrency>> currencies() => _writer.read((db) async {
    final rows = await db.query(
      'synced_entities',
      columns: ['json'],
      where: 'entity = ?',
      whereArgs: ['currency'],
    );
    final out = <FxCurrency>[];
    for (final r in rows) {
      final c = FxCurrency.fromJson(decodeJsonMap(r['json']));
      if (c != null) out.add(c);
    }
    out.sort((a, b) => a.code.compareTo(b.code));
    return out;
  });
}
