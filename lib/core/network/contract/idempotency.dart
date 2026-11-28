import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

/// Idempotency keys (doc section 8): one fresh UUID per user intent,
/// PERSISTED BEFORE SENDING, reused for every retry of that intent (timeout,
/// drop, app restart), never for a different action.
///
/// An intent is identified by endpoint + canonical body. A retry of the same
/// payload (after a timeout or a restart) finds the stored key; once the
/// intent ends with an outcome the server stored, [complete] drops the key,
/// so the same payload sent again later is a NEW intent with a new key.
class IdempotencyKeyStore {
  IdempotencyKeyStore({
    required Future<String?> Function(String key) read,
    required Future<void> Function(String key, String? value) write,
    Uuid? uuid,
    DateTime Function()? now,
    this.ttl = const Duration(hours: 6),
  }) : _now = now ?? DateTime.now,
       _read = read,
       _write = write,
       _uuid = uuid ?? const Uuid();

  static const header = 'Idempotency-Key';
  static const replayedHeader = 'Idempotent-Replayed';
  static const _prefix = 'idem_key_';

  final Future<String?> Function(String) _read;
  final Future<void> Function(String, String?) _write;
  final Uuid _uuid;
  final DateTime Function() _now;

  /// A key not completed within this long is dropped: the user abandoned
  /// the attempt, so the same payload later is a new intent (reusing the
  /// key would replay the old stored result instead of applying it).
  final Duration ttl;

  static String intentFor(String path, Object? body) {
    final canonical = jsonEncode(_canon({'p': path, 'b': body}));
    return sha256.convert(utf8.encode(canonical)).toString();
  }

  static Object? _canon(Object? v) {
    if (v is Map) {
      final keys = v.keys.map((k) => k.toString()).toList()..sort();
      return {for (final k in keys) k: _canon(v[k])};
    }
    if (v is List) return [for (final i in v) _canon(i)];
    if (v == null || v is num || v is bool || v is String) return v;
    return v.toString();
  }

  /// The key for [intent]: the stored one if present, else a new one that is
  /// written BEFORE this returns (so before any send).
  Future<String> keyFor(String intent) async {
    final stored = await _read('$_prefix$intent');
    if (stored != null) {
      final parts = stored.split('|');
      final at = parts.length == 2 ? int.tryParse(parts[1]) : null;
      if (at != null &&
          Uuid.isValidUUID(fromString: parts[0]) &&
          _now().millisecondsSinceEpoch - at < ttl.inMilliseconds) {
        return parts[0];
      }
    }
    final fresh = _uuid.v4();
    await _write('$_prefix$intent', '$fresh|${_now().millisecondsSinceEpoch}');
    return fresh;
  }

  Future<void> complete(String intent) => _write('$_prefix$intent', null);

  /// Whether the outcome ends the intent: a 2xx, or a 400 (a stored
  /// VALIDATION_ERROR is replayed, so the corrected request needs a new
  /// key). Everything else (5xx, 429, 408, 409, state errors, no response)
  /// keeps the key so the retry can still succeed or be recognised.
  static bool endsIntent({Response? response, DioException? error}) {
    final r = response ?? error?.response;
    if (r == null) return false;
    final s = r.statusCode ?? 0;
    return (s >= 200 && s < 300) || s == 400;
  }

  /// `Idempotent-Replayed: true`: the stored result of the first attempt.
  static bool isReplay(Response r) =>
      r.headers.value(replayedHeader)?.toLowerCase() == 'true';
}
