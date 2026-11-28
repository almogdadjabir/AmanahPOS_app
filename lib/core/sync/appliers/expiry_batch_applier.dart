import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../offline/stock_index_schema.dart';
import '../contract/sync_contract.dart';
import 'applier_support.dart';
import 'synced_entity_applier.dart';

/// Server expiry_batch -> `synced_entities`, mirrored into the indexed
/// `expiry_batches` table the Stock screen counts and pages from.
class ExpiryBatchApplier extends SyncedEntityApplier {
  ExpiryBatchApplier({super.store});

  @override
  String get entity => 'expiry_batch';

  @override
  Set<String> get tables => {...super.tables, 'expiry_batches'};

  @override
  Future<void> apply(Transaction txn, PullChange change) async {
    await super.apply(txn, change);
    if (change.id.isEmpty) return;
    final r = await txn.query(
      'synced_entities',
      columns: ['json'],
      where: 'entity = ? AND id = ?',
      whereArgs: [entity, change.id],
      limit: 1,
    );
    Map<String, dynamic>? j;
    if (r.isNotEmpty) {
      try {
        final d = jsonDecode(r.first['json'] as String);
        if (d is Map) j = Map<String, dynamic>.from(d);
      } on FormatException {
        j = null;
      }
    }
    await StockIndexSchema.syncExpiryBatch(txn, change.id, j);
  }

  @override
  String? validate(Map<String, dynamic> d) {
    if (d['product'] is! String || d['shop'] is! String) return 'bad refs';
    if (!decimalOk(d['quantity'])) return 'bad quantity';
    return null;
  }
}
