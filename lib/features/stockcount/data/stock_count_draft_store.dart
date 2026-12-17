import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// One counted product inside a saved draft.
class CountDraftEntry {
  const CountDraftEntry({
    required this.productId,
    required this.text,
    required this.system,
  });

  final String productId;

  /// What was typed (kept as typed, so the field shows it again).
  final String text;

  /// The recorded quantity (thousandths) when the product was first counted:
  /// the baseline the difference is taken from, exactly as when it was typed.
  final BigInt system;

  Map<String, Object?> toJson() => {
    'p': productId,
    't': text,
    's': system.toString(),
  };

  static CountDraftEntry? fromJson(Object? j) {
    if (j is! Map) return null;
    final p = j['p'];
    final t = j['t'];
    final s = BigInt.tryParse('${j['s']}');
    if (p is! String || t is! String || s == null) return null;
    return CountDraftEntry(productId: p, text: t, system: s);
  }
}

/// A saved, unfinished count.
class CountDraft {
  const CountDraft({required this.savedAt, required this.entries});

  final DateTime savedAt;
  final List<CountDraftEntry> entries;

  int get counted => entries.length;
}

/// Keeps an unfinished stock count on the device so an hours-long count
/// survives leaving the screen or a restart. It only holds what was TYPED:
/// stock itself changes only when the count is applied.
///
/// One draft per [scope] (user, business and shop), so another account on
/// the same phone never sees it.
class StockCountDraftStore {
  StockCountDraftStore({
    Future<SharedPreferences> Function()? prefs,
    DateTime Function()? now,
  }) : _open = prefs ?? SharedPreferences.getInstance,
       _now = now ?? DateTime.now;

  // Opened on first use: building the store touches nothing.
  final Future<SharedPreferences> Function() _open;
  Future<SharedPreferences> get _prefs => _open();
  final DateTime Function() _now;

  static String key(String scope) => 'stock_count_draft_v1:$scope';

  Future<CountDraft?> load(String scope) async {
    final p = await _prefs;
    final raw = p.getString(key(scope));
    if (raw == null) return null;
    try {
      final d = jsonDecode(raw);
      if (d is! Map) return null;
      final at = DateTime.tryParse('${d['at']}');
      final list = d['e'];
      if (at == null || list is! List) return null;
      final entries = [for (final e in list) ?CountDraftEntry.fromJson(e)];
      if (entries.isEmpty) return null;
      return CountDraft(savedAt: at, entries: entries);
    } on FormatException {
      return null;
    }
  }

  Future<void> save(String scope, List<CountDraftEntry> entries) async {
    final p = await _prefs;
    if (entries.isEmpty) {
      await p.remove(key(scope));
      return;
    }
    await p.setString(
      key(scope),
      jsonEncode({
        'at': _now().toUtc().toIso8601String(),
        'e': [for (final e in entries) e.toJson()],
      }),
    );
  }

  Future<void> clear(String scope) async => (await _prefs).remove(key(scope));
}
