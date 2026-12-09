import 'package:amana_pos/core/network/network_monitor.dart';
import 'package:amana_pos/core/offline/presentation/bloc/offline_status_bloc.dart';
import 'package:amana_pos/core/sync/db_change_notifier.dart';
import 'package:amana_pos/core/sync/sync_schema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Network extends Mock implements NetworkMonitor {}

void main() {
  test('the pending count follows the outbox, not only reconnects', () async {
    final network = _Network();
    when(() => network.isOnline).thenAnswer((_) async => true);
    when(() => network.onStatusChanged).thenAnswer((_) => const Stream.empty());
    final notifier = DbChangeNotifier();
    addTearDown(notifier.dispose);

    var unsynced = 5;
    final bloc = OfflineStatusBloc(
      networkMonitor: network,
      outboxUnsyncedCount: () async => unsynced,
      outboxChanges: notifier.changes,
    );
    addTearDown(bloc.close);
    bloc.add(const OnOfflineStatusStarted());
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(bloc.state.pendingSalesCount, 5);

    unsynced = 0; // the engine pushed everything
    notifier.notify({SyncTables.outbox});
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(bloc.state.pendingSalesCount, 0);
  });
}
