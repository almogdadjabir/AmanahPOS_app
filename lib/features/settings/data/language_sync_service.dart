import 'package:amana_pos/common/services/local/local_storage.dart';
import 'package:amana_pos/config/constants.dart';

/// Tells the server the language the user picked
/// (`PATCH /api/v1/auth/language/`), pinning this device's push language.
///
/// The UI never waits on it: the locale is applied first. A failed call
/// leaves a pending flag that [flushPending] retries once a session exists
/// (app start, login, token refresh).
class LanguageSyncService {
  LanguageSyncService({
    required this.patch,
    required this.hasSession,
    required this.fcmToken,
    required this.cache,
  });

  final Future<bool> Function(String language, String? deviceToken) patch;
  final Future<bool> Function() hasSession;
  final Future<String?> Function() fcmToken;
  final CacheStorage cache;

  static const pendingKey = 'language_pending_sync';

  Future<void> push(String language) async {
    try {
      if (!await hasSession()) return; // nothing to tell anyone yet
      if (await patch(language, await fcmToken())) {
        await cache.save(pendingKey, null);
      } else {
        await cache.save(pendingKey, language);
      }
    } catch (_) {
      try {
        await cache.save(pendingKey, language);
      } catch (_) {}
    }
  }

  Future<void> flushPending() async {
    try {
      final pending = await cache.getValue(pendingKey);
      if (pending == null || pending.isEmpty) return;
      // Replay what the user has NOW, not a stale earlier pick.
      final current = await cache.getValue(Constants.appLocale);
      await push(current != null && current.isNotEmpty ? current : pending);
    } catch (_) {}
  }
}
