import 'package:sqflite/sqflite.dart';

import '../../fx/fx_local.dart';
import '../../fx/fx_pricing.dart';
import '../change_applier.dart';
import '../contract/sync_contract.dart';
import '../outbox/outbox_entry.dart';
import 'applier_support.dart';
import 'synced_entities_store.dart';

/// `fx_rate` (the rate history; owner/manager devices only) -> the generic
/// `synced_entities` store, plus the result of this device's own
/// `fx_rate.confirm` mutation.
///
/// When the server answers `superseded` or `rejected` the local catalog is
/// put back on the server's `current_rate` here, in the engine's transaction
/// and without waiting for the business row (echo filtering can swallow it).
/// A `duplicate` is never acted on: it replays an old answer.
class FxRateApplier implements ChangeApplier {
  FxRateApplier({
    SyncedEntitiesStore store = const SyncedEntitiesStore(),
    FxLocal fx = const FxLocal(),
  }) : _store = store,
       _fx = fx;

  final SyncedEntitiesStore _store;
  final FxLocal _fx;

  @override
  String get entity => FxLocal.eventEntity;

  /// `synced_entities` slot holding the last conflict, shown once on Home.
  static const String noticeEntity = 'fx_rate_notice';
  static const String noticeId = 'last';

  /// The event row is keyed by its client id; a pulled copy must not wait
  /// behind our own pending `confirm`.
  @override
  bool get skipWhenLocalPending => false;

  @override
  Set<String> get tables => const {'synced_entities', 'products'};

  @override
  Future<int?> localVersion(Transaction txn, PullChange change) async => null;

  @override
  Future<void> apply(Transaction txn, PullChange change) async {
    final id = change.id;
    if (id.isEmpty) return logSkip(entity, id, 'empty id');
    if (change.op == 'delete' || change.data?['deleted'] == true) {
      await _store.delete(txn, entity, id);
      return;
    }
    final d = change.data;
    if (d == null || !decimalOk(d['rate'])) {
      return logSkip(entity, id, 'malformed');
    }
    await _store.upsert(txn, entity, id, change.version, {...d, 'id': id});
  }

  @override
  Future<void> onPushResult(
    Transaction txn,
    OutboxEntry sent,
    PushResult result,
  ) async {
    if (sent.op != 'confirm') return;
    final status = result.extra['fx_status'] as String?;
    final reason = result.extra['fx_reason'] as String?;
    final stored = await txn.query(
      'synced_entities',
      columns: ['json', 'version'],
      where: 'entity = ? AND id = ?',
      whereArgs: [entity, sent.entityId],
      limit: 1,
    );
    if (stored.isNotEmpty && result.status != PushStatus.duplicate) {
      final j = decodeJsonMap(stored.first['json']);
      j['status'] =
          status ??
          (result.status == PushStatus.rejected ? 'rejected' : j['status']);
      j['reason'] = reason ?? result.code;
      j['local'] = false;
      if (result.extra['products_repriced'] is int) {
        j['products_repriced'] = result.extra['products_repriced'];
      }
      await _store.upsert(
        txn,
        entity,
        sent.entityId,
        stored.first['version'] as int?,
        j,
      );
    }
    if (result.status != PushStatus.applied) return;
    if (status != 'superseded' && status != 'rejected') return;
    // One card on Home explains it (the prices are already corrected here).
    await _store.upsert(txn, noticeEntity, noticeId, null, {
      'kind': status,
      'reason': reason,
      'rate': result.extra['current_rate'],
      'at': DateTime.now().toUtc().toIso8601String(),
    });
    await _reapplyCurrent(
      txn,
      rate: result.extra['current_rate'],
      eventId: result.extra['current_rate_event_id'] as String?,
    );
  }

  /// Puts the local catalog on the server's current rate, no exclusions. A
  /// null rate means the server has none: prices stay, FX goes off locally.
  Future<void> _reapplyCurrent(
    Transaction txn, {
    required Object? rate,
    required String? eventId,
  }) async {
    final biz = await _fx.loadBusiness(txn);
    if (biz == null) return;
    final r = FxPricing.tryParse(rate);
    if (r == null) {
      await _fx.setBusinessRate(
        txn,
        biz,
        rate: null,
        eventId: null,
        confirmedAt: null,
        enabled: false,
      );
      return;
    }
    try {
      await _fx.repriceAll(txn, biz, r, eventId: eventId);
    } on FxRateInvalidException {
      return;
    }
    await _fx.setBusinessRate(
      txn,
      biz,
      rate: r,
      eventId: eventId,
      confirmedAt: biz.rateConfirmedAt,
    );
  }
}

/// `currency` (global list of supported currencies; bootstrap only).
class CurrencyApplier implements ChangeApplier {
  CurrencyApplier({SyncedEntitiesStore store = const SyncedEntitiesStore()})
    : _store = store;

  final SyncedEntitiesStore _store;

  static const String entityName = 'currency';

  @override
  String get entity => entityName;

  @override
  bool get skipWhenLocalPending => false;

  @override
  Set<String> get tables => const {'synced_entities'};

  @override
  Future<int?> localVersion(Transaction txn, PullChange change) async => null;

  @override
  Future<void> apply(Transaction txn, PullChange change) async {
    final id = change.id;
    if (id.isEmpty) return logSkip(entity, id, 'empty id');
    final d = change.data;
    if (change.op == 'delete' ||
        d == null ||
        d['deleted'] == true ||
        d['is_active'] == false) {
      await _store.delete(txn, entity, id);
      return;
    }
    if (d['code'] is! String) return logSkip(entity, id, 'malformed');
    await _store.upsert(txn, entity, id, change.version, {...d, 'id': id});
  }

  @override
  Future<void> onPushResult(
    Transaction txn,
    OutboxEntry sent,
    PushResult result,
  ) async {}
}
