import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../change_applier.dart';
import '../contract/sync_contract.dart';
import '../outbox/outbox_entry.dart';
import 'applier_support.dart';
import 'synced_entities_store.dart';

/// Server business -> `synced_entities` (full feed row) and, ONLY when the
/// legacy `businesses` row already exists, a merge of its scalar keys. The
/// legacy row is never inserted: the feed lacks owner, active_subscription
/// and counts, and auth treats a cached row as complete. The feed's
/// `logo_url` is merged into the legacy row's `logo`, so a logo changed on
/// the dashboard or the desktop POS reaches this phone with the next pull.
class BusinessApplier implements ChangeApplier {
  BusinessApplier({SyncedEntitiesStore store = const SyncedEntitiesStore()})
    : _store = store;

  final SyncedEntitiesStore _store;

  static const _mergeKeys = [
    'name',
    'slug',
    'business_type',
    'address',
    'phone',
    'email',
    'tax_enabled',
    'tax_name',
    'tax_rate',
    'tax_inclusive',
    'is_active',
    'updated_at',
  ];

  @override
  String get entity => 'business';

  @override
  bool get skipWhenLocalPending => true;

  @override
  Set<String> get tables => const {'businesses', 'synced_entities'};

  @override
  Future<int?> localVersion(Transaction txn, PullChange change) =>
      _store.localVersion(txn, entity, change.id);

  @override
  Future<void> apply(Transaction txn, PullChange change) async {
    final id = change.id;
    if (id.isEmpty) return logSkip(entity, id, 'empty id');
    if (change.op == 'delete') {
      await _store.delete(txn, entity, id);
      return;
    }
    final d = change.data;
    final version = versionOf(change);
    if (d == null || version == null || d['name'] is! String) {
      return logSkip(entity, id, 'malformed');
    }
    final tax = d['tax_rate'];
    if (tax != null && !decimalOk(tax)) {
      return logSkip(entity, id, 'bad tax_rate');
    }
    final stored = await _store.localVersion(txn, entity, id);
    if (stored != null && stored >= version) return;
    await _store.upsert(txn, entity, id, version, {...d, 'id': id});

    final rows = await txn.query(
      'businesses',
      columns: ['json'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return;
    final j = decodeJsonMap(rows.first['json']);
    for (final k in _mergeKeys) {
      if (d.containsKey(k)) j[k] = d[k];
    }
    if (d.containsKey('logo_url')) j['logo'] = d['logo_url'];
    await txn.update(
      'businesses',
      {
        'json': jsonEncode(j),
        'version': version,
        if (d['updated_at'] is String) 'updated_at': d['updated_at'],
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> onPushResult(
    Transaction txn,
    OutboxEntry sent,
    PushResult result,
  ) async {
    // A business-rule refusal of the FX settings does not reject the
    // mutation: it comes back as a warning. Keep the code for the settings
    // screen to show once (the server re-sends the business row itself).
    for (final w in result.warnings) {
      const prefix = 'fx_settings_rejected:';
      if (!w.startsWith(prefix)) continue;
      await _store.upsert(txn, fxNoticeEntity, fxNoticeId, null, {
        'code': w.substring(prefix.length),
        'at': DateTime.now().toUtc().toIso8601String(),
      });
      return;
    }
  }

  /// `synced_entities` slot holding the last refused FX setting.
  static const String fxNoticeEntity = 'fx_settings_notice';
  static const String fxNoticeId = 'last';
}
