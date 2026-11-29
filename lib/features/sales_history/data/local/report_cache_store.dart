import 'dart:convert';

import 'package:amana_pos/core/offline/offline_db.dart';
import 'package:amana_pos/features/sales_history/data/models/sales_report_dto.dart';
import 'package:sqflite/sqflite.dart';

/// A report read back from the device.
class CachedReport {
  const CachedReport({
    required this.report,
    required this.previous,
    required this.cachedAt,
  });

  final SalesReport report;
  final SalesReport? previous;
  final DateTime cachedAt;
}

/// The last loaded sales report per day range, so Reports can show the
/// numbers (marked "offline") when the server cannot be reached. Small: the
/// newest [maxEntries] ranges. The table is created on first use, like the
/// dashboard cache, and wiped with the other offline data on sign-out.
class ReportCacheStore {
  ReportCacheStore(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  static const String table = 'report_cache';
  static const int maxEntries = 12;
  static const String createSql =
      'CREATE TABLE IF NOT EXISTS $table ('
      'cache_key TEXT PRIMARY KEY, json TEXT NOT NULL, cached_at TEXT NOT NULL)';

  final OfflineDb _db;
  final DateTime Function() _clock;

  /// `2026-11-23|2026-11-29`: the resolved days, never the preset, so
  /// yesterday's "Today" is not shown as today's.
  static String keyFor(DateTime from, DateTime to, {String? shopId}) {
    String d(DateTime t) =>
        '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
    return '${d(from)}|${d(to)}${shopId == null ? '' : '|$shopId'}';
  }

  Future<CachedReport?> read(String key) async {
    final db = await _db.database;
    await db.execute(createSql);
    final rows = await db.query(
      table,
      where: 'cache_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    try {
      final j = jsonDecode(rows.first['json'] as String) as Map;
      final prev = j['previous'];
      return CachedReport(
        report: SalesReportDto.fromJson(
          Map<String, dynamic>.from(j['report'] as Map),
        ).toDomain(),
        previous: prev is Map
            ? SalesReportDto.fromJson(
                Map<String, dynamic>.from(prev),
              ).toDomain()
            : null,
        cachedAt:
            DateTime.tryParse(rows.first['cached_at'] as String)?.toLocal() ??
            _clock(),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> write(
    String key,
    SalesReport report,
    SalesReport? previous,
  ) async {
    final db = await _db.database;
    await db.execute(createSql);
    await db.insert(table, {
      'cache_key': key,
      'json': jsonEncode({
        'report': report.toJson(),
        'previous': previous?.toJson(),
      }),
      'cached_at': _clock().toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    await db.delete(
      table,
      where:
          'cache_key NOT IN (SELECT cache_key FROM $table ORDER BY cached_at DESC LIMIT $maxEntries)',
    );
  }
}
