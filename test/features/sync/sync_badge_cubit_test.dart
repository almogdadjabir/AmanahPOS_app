import 'dart:async';

import 'package:amana_pos/core/sync/db_change_notifier.dart';
import 'package:amana_pos/core/sync/sync_engine.dart';
import 'package:amana_pos/features/sync/presentation/bloc/sync_badge_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

/// Review M3: the badge count follows local outbox writes (discard / retry
/// / a new sale), not only engine status changes.
void main() {
  badgeRaceTests();
  test('an outbox table change refreshes the unsynced count', () async {
    final status = StreamController<SyncStatus>.broadcast();
    final notifier = DbChangeNotifier();
    var count = 3;
    final cubit = SyncBadgeCubit(
      status: status.stream,
      initial: const SyncStatus(),
      unsyncedCount: () async => count,
      tableChanges: notifier.changes,
    );
    await cubit.stream.firstWhere((s) => s.unsynced == 3);

    count = 2; // a discard removed one row; the engine did not run
    notifier.notify({'outbox'});
    await cubit.stream
        .firstWhere((s) => s.unsynced == 2)
        .timeout(const Duration(seconds: 2));

    // Unrelated tables do not re-query.
    count = 1;
    notifier.notify({'products'});
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(cubit.state.unsynced, 2);

    await cubit.close();
    await status.close();
    notifier.dispose();
  });
}

void badgeRaceTests() {
  test(
    'starts unloaded (no false "all synced") and loads once counted',
    () async {
      final cubit = SyncBadgeCubit(
        status: const Stream<SyncStatus>.empty(),
        initial: const SyncStatus(),
        unsyncedCount: () async => 4,
      );
      expect(cubit.state.loaded, isFalse);
      final s = await cubit.stream.firstWhere((s) => s.loaded);
      expect(s.unsynced, 4);
      await cubit.close();
    },
  );

  test('a slow older count never overwrites a newer one', () async {
    final status = StreamController<SyncStatus>.broadcast();
    final first = Completer<int>();
    var calls = 0;
    final cubit = SyncBadgeCubit(
      status: status.stream,
      initial: const SyncStatus(),
      unsyncedCount: () {
        calls++;
        return calls == 1 ? first.future : Future.value(1);
      },
    );
    // Query 1 is stuck; a change arrives meanwhile and is coalesced.
    status.add(const SyncStatus());
    await Future<void>.delayed(Duration.zero);
    expect(calls, 1);
    first.complete(9); // stale answer
    final last = await cubit.stream
        .firstWhere((s) => s.unsynced == 1)
        .timeout(const Duration(seconds: 2));
    expect(last.unsynced, 1);
    expect(calls, 2); // exactly one re-read, not one per change
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(cubit.state.unsynced, 1);
    await cubit.close();
    await status.close();
  });
}
