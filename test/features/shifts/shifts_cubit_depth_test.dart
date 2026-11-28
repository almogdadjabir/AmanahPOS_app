import 'package:amana_pos/core/features/business_features.dart';
import 'package:amana_pos/features/shifts/domain/shift_reconciler.dart';
import 'package:amana_pos/features/shifts/domain/shift_service.dart';
import 'package:amana_pos/features/shifts/presentation/shifts_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/sync/support/test_db.dart';
import '../pos/support/sale_fixture.dart';

void main() {
  test('a sync change keeps the history depth the user scrolled to', () async {
    final f = await SaleFixture.on(await openTestDb());
    await f.db.insert('synced_entities', {
      'entity': 'business',
      'id': 'b1',
      'json': '{"shifts_mode":"manual"}',
    });
    for (var i = 0; i < 45; i++) {
      final day = DateTime.utc(2026, 1, 1).add(Duration(days: i));
      await f.db.insert('shifts', {
        'id': 'sh$i',
        'shop_id': kShop,
        'opened_at': day.toIso8601String(),
        'closed_at': day.add(const Duration(hours: 8)).toIso8601String(),
        'sync_state': 'synced',
      });
    }
    final features = BusinessFeaturesService(db: f.odb, notifier: f.notifier);
    await features.load();
    final service = ShiftService(
      writer: f.writer,
      state: f.state,
      features: () => features.current,
      actor: () =>
          const ShiftActor(id: kCashier, name: 'Sara', canManage: true),
      shopId: () => kShop,
      now: () => f.clock,
    );
    final cubit = ShiftsCubit(
      service: service,
      reconciler: ShiftReconciler(
        service: service,
        db: () => f.odb.database,
        features: () => features.current,
        shopId: () => kShop,
        timezone: () async => null,
      ),
      features: features,
      db: f.odb,
      notifier: f.notifier,
      shopId: () => kShop,
      now: () => f.clock,
    );
    addTearDown(() async {
      await cubit.close();
      await features.dispose();
      f.notifier.dispose();
      await f.db.close();
    });

    await cubit.load();
    expect(cubit.state.history.length, 20);
    await cubit.loadMore();
    await cubit.loadMore();
    expect(cubit.state.history.length, 45);

    f.notifier.notify({'shifts'});
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(cubit.state.history.length, 45);
    expect(cubit.state.hasMore, isFalse);
  });
}
