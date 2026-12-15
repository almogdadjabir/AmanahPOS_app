import 'package:amana_pos/common/services/local/local_storage.dart';
import 'package:amana_pos/features/pin/data/pin_hasher.dart';
import 'package:amana_pos/features/pin/data/pin_user_record.dart';

enum ChangePinResult { success, pinTaken, userNotFound }

class PinVaultService {
  PinVaultService(this._cache);

  final CacheStorage _cache;
  static const _key = 'pin_vault';
  static const _escalation = [30, 60, 120, 300];

  Future<Map<String, dynamic>> _read() async {
    final raw = await _cache.getObject(_key);
    if (raw is Map) return raw.cast<String, dynamic>();
    return {
      'version': 1,
      'lockedUntil': null,
      'failedAttempts': 0,
      'users': [],
    };
  }

  Future<void> _write(Map<String, dynamic> vault) async {
    await _cache.saveObject(_key, vault);
  }

  static String _scope(PinUserRecord u) =>
      u.tenantId.isNotEmpty ? u.tenantId : u.businessId;

  List<PinUserRecord> _users(Map<String, dynamic> vault) {
    final all = ((vault['users'] as List?) ?? const [])
        .map((e) => PinUserRecord.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
    if (all.length < 2) return all;
    final scopes = all.map(_scope).where((s) => s.isNotEmpty).toSet();
    if (scopes.length < 2) return all;
    final newest = all.reduce(
      (a, b) =>
          (DateTime.tryParse(b.enrolledAt) ?? DateTime(0)).isAfter(
            DateTime.tryParse(a.enrolledAt) ?? DateTime(0),
          )
          ? b
          : a,
    );
    final keep = _scope(newest);
    return all.where((u) => _scope(u) == keep).toList();
  }

  Future<bool> hasAnyEnrolled() async => _users(await _read()).isNotEmpty;

  Future<bool> isUserEnrolled(String userId) async =>
      _users(await _read()).any((u) => u.userId == userId);

  Future<bool> isPinTaken(String pin) async {
    for (final u in _users(await _read())) {
      final hash = await PinHasher.hashPinAsync(pin, u.pinSalt);
      if (hash == u.pinHash) return true;
    }
    return false;
  }

  Future<void> enrollUser(PinUserRecord record) async {
    final vault = await _read();
    final scope = _scope(record);
    final users = _users(vault)
      ..removeWhere(
        (u) =>
            u.userId == record.userId ||
            (scope.isNotEmpty && _scope(u).isNotEmpty && _scope(u) != scope),
      );
    users.add(record);
    vault['users'] = users.map((u) => u.toJson()).toList();
    await _write(vault);
  }

  Future<PinUserRecord?> findUserByPin(String pin) async {
    final vault = await _read();
    final users = _users(vault);
    for (var i = 0; i < users.length; i++) {
      final u = users[i];
      if (await PinHasher.hashPinAsync(pin, u.pinSalt) == u.pinHash) {
        final updated = u.copyWith(
          lastUnlockAt: DateTime.now().toIso8601String(),
        );
        users[i] = updated;
        vault['users'] = users.map((e) => e.toJson()).toList();
        vault['failedAttempts'] = 0;
        vault['lockedUntil'] = null;
        await _write(vault);
        return updated;
      }
    }
    return null;
  }

  Future<List<PinUserRecord>> allUsers() async => _users(await _read());

  /// Unlocks [userId] after the device biometric succeeded: same bookkeeping
  /// as a correct PIN (stamps the unlock, clears failed attempts).
  Future<PinUserRecord?> unlockUser(String userId) async {
    final vault = await _read();
    final users = _users(vault);
    final i = users.indexWhere((u) => u.userId == userId);
    if (i < 0) return null;
    final updated = users[i].copyWith(
      lastUnlockAt: DateTime.now().toIso8601String(),
    );
    users[i] = updated;
    vault['users'] = users.map((e) => e.toJson()).toList();
    vault['failedAttempts'] = 0;
    vault['lockedUntil'] = null;
    await _write(vault);
    return updated;
  }

  Future<void> recordFailedAttempt() async {
    final vault = await _read();
    final attempts = ((vault['failedAttempts'] as int?) ?? 0) + 1;
    vault['failedAttempts'] = attempts;
    if (attempts % 5 == 0) {
      final idx = (attempts ~/ 5) - 1;
      final secs = _escalation[idx.clamp(0, _escalation.length - 1)];
      vault['lockedUntil'] = DateTime.now()
          .add(Duration(seconds: secs))
          .toIso8601String();
    }
    await _write(vault);
  }

  Future<void> clearAttempts() async {
    final vault = await _read();
    vault['failedAttempts'] = 0;
    vault['lockedUntil'] = null;
    await _write(vault);
  }

  Future<Duration> lockoutRemaining() async {
    final vault = await _read();
    final iso = vault['lockedUntil'] as String?;
    if (iso == null) return Duration.zero;
    final until = DateTime.tryParse(iso);
    if (until == null) return Duration.zero;
    final diff = until.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  Future<void> removeUser(String userId) async {
    final vault = await _read();
    final users = _users(vault)..removeWhere((u) => u.userId == userId);
    vault['users'] = users.map((u) => u.toJson()).toList();
    await _write(vault);
  }

  /// Keeps enrolled records on the live token pair. Refresh tokens rotate, so
  /// the pair saved at enrolment is blacklisted after the first refresh;
  /// restoring it on unlock would end the session. Matches by the refresh
  /// token that was just replaced.
  Future<void> updateTokens({
    required String oldRefresh,
    required String access,
    required String refresh,
  }) async {
    final vault = await _read();
    final users = _users(vault);
    var changed = false;
    for (var i = 0; i < users.length; i++) {
      final u = users[i];
      if (u.refreshToken != oldRefresh) continue;
      users[i] = PinUserRecord(
        userId: u.userId,
        businessId: u.businessId,
        tenantId: u.tenantId,
        fullName: u.fullName,
        role: u.role,
        phone: u.phone,
        pinSalt: u.pinSalt,
        pinHash: u.pinHash,
        accessToken: access,
        refreshToken: refresh,
        profileJson: u.profileJson,
        enrolledAt: u.enrolledAt,
        lastUnlockAt: u.lastUnlockAt,
      );
      changed = true;
    }
    if (!changed) return;
    vault['users'] = users.map((e) => e.toJson()).toList();
    await _write(vault);
  }

  Future<void> clearVault() async {
    await _cache.saveObject(_key, null);
  }

  Future<ChangePinResult> changePin(String userId, String newPin) async {
    final vault = await _read();
    final users = _users(vault);
    final index = users.indexWhere((u) => u.userId == userId);
    if (index < 0) return ChangePinResult.userNotFound;

    // Reject if a DIFFERENT user already uses this PIN.
    for (var i = 0; i < users.length; i++) {
      if (i == index) continue;
      if (await PinHasher.hashPinAsync(newPin, users[i].pinSalt) ==
          users[i].pinHash) {
        return ChangePinResult.pinTaken;
      }
    }

    final old = users[index];
    final salt = PinHasher.generateSalt();
    users[index] = PinUserRecord(
      userId: old.userId,
      businessId: old.businessId,
      tenantId: old.tenantId,
      fullName: old.fullName,
      role: old.role,
      phone: old.phone,
      pinSalt: salt,
      pinHash: await PinHasher.hashPinAsync(newPin, salt),
      accessToken: old.accessToken,
      refreshToken: old.refreshToken,
      profileJson: old.profileJson,
      enrolledAt: old.enrolledAt,
      lastUnlockAt: old.lastUnlockAt,
    );
    vault['users'] = users.map((e) => e.toJson()).toList();
    await _write(vault);
    return ChangePinResult.success;
  }
}
