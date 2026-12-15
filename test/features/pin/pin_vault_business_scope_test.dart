import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:amana_pos/common/services/local/local_storage.dart';
import 'package:amana_pos/features/pin/data/pin_hasher.dart';
import 'package:amana_pos/features/pin/data/pin_user_record.dart';
import 'package:amana_pos/features/pin/data/pin_vault_service.dart';

class _FakeCache extends Mock implements CacheStorage {}

/// The PIN vault belongs to ONE business at a time. A second business signing
/// in on the same phone must never leave the first business's PIN, tokens or
/// tenant able to unlock (Sudani PIN 1111 opened the Sudani shop while the UAE
/// shop was signed in).
void main() {
  late _FakeCache cache;
  late PinVaultService service;
  Map<String, Object?> store = {};

  PinUserRecord record(
    String userId,
    String pin, {
    required String business,
    String enrolledAt = '2026-12-15T10:00:00.000',
    String? tenant,
  }) {
    final salt = PinHasher.generateSalt();
    return PinUserRecord(
      userId: userId,
      businessId: business,
      tenantId: tenant ?? business,
      fullName: 'User $userId',
      role: 'owner',
      phone: '+1',
      pinSalt: salt,
      pinHash: PinHasher.hashPin(pin, salt),
      accessToken: 'acc-$userId',
      refreshToken: 'ref-$userId',
      profileJson: {'id': userId},
      enrolledAt: enrolledAt,
      lastUnlockAt: enrolledAt,
    );
  }

  setUp(() {
    cache = _FakeCache();
    store = {};
    when(
      () => cache.getObject('pin_vault'),
    ).thenAnswer((_) async => store['pin_vault']);
    when(() => cache.saveObject('pin_vault', any())).thenAnswer((inv) async {
      store['pin_vault'] = inv.positionalArguments[1];
      return true;
    });
    service = PinVaultService(cache);
  });

  test(
    'enrolling a user of another business evicts the old business',
    () async {
      await service.enrollUser(record('sudani', '1111', business: 'sd'));
      await service.enrollUser(record('uae', '1234', business: 'ae'));

      expect((await service.allUsers()).map((u) => u.userId), ['uae']);
      expect(await service.findUserByPin('1111'), isNull);
      expect((await service.findUserByPin('1234'))?.userId, 'uae');
    },
  );

  test('a second user of the SAME business keeps the first', () async {
    await service.enrollUser(record('owner', '1111', business: 'sd'));
    await service.enrollUser(record('cashier', '2222', business: 'sd'));

    expect((await service.allUsers()).length, 2);
    expect((await service.findUserByPin('1111'))?.userId, 'owner');
  });

  test('the old business PIN is free again after a switch', () async {
    await service.enrollUser(record('sudani', '1111', business: 'sd'));
    await service.enrollUser(record('uae', '1234', business: 'ae'));

    expect(await service.isPinTaken('1111'), isFalse);
  });

  test(
    'a vault already holding two businesses keeps only the newest',
    () async {
      // Written by the old build: both businesses side by side.
      store['pin_vault'] = {
        'version': 1,
        'lockedUntil': null,
        'failedAttempts': 0,
        'users': [
          record(
            'sudani',
            '1111',
            business: 'sd',
            enrolledAt: '2026-12-14T09:00:00.000',
          ).toJson(),
          record(
            'uae',
            '1234',
            business: 'ae',
            enrolledAt: '2026-12-15T09:00:00.000',
          ).toJson(),
        ],
      };

      expect((await service.allUsers()).map((u) => u.userId), ['uae']);
      expect(await service.findUserByPin('1111'), isNull);
      expect(await service.isUserEnrolled('sudani'), isFalse);
    },
  );
}
