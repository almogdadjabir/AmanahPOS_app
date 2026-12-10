import 'dart:async';

import 'package:amana_pos/core/sync/sync_engine.dart';
import 'package:amana_pos/core/sync/sync_schema.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Header / screen badge: unsynced outbox count + engine phase. Reachability
/// comes from the engine's server ping ([SyncStatus.serverReachable]), never
/// from device Wi-Fi.
class SyncBadgeState extends Equatable {
  final int unsynced;
  final SyncStatus status;

  /// False until the first count is read: until then the badge renders
  /// nothing instead of a false "All synced".
  final bool loaded;
  const SyncBadgeState({
    required this.unsynced,
    required this.status,
    this.loaded = true,
  });

  @override
  List<Object?> get props => [
    loaded,
    unsynced,
    status.phase,
    status.block,
    status.serverReachable,
    status.rejected,
    status.lastSyncedAt,
  ];
}

class SyncBadgeCubit extends Cubit<SyncBadgeState> {
  SyncBadgeCubit({
    required Stream<SyncStatus> status,
    required SyncStatus initial,
    required Future<int> Function() unsyncedCount,
    Stream<Set<String>>? tableChanges,
  }) : _unsynced = unsyncedCount,
       super(SyncBadgeState(unsynced: 0, status: initial, loaded: false)) {
    _sub = status.listen(_onStatus);
    // Local outbox writes (a sale, a discard / retry on the pending screen)
    // change the count without any engine status change (review M3).
    _tablesSub = tableChanges?.listen((t) {
      if (t.contains(SyncTables.outbox)) _onStatus(state.status);
    });
    _onStatus(initial);
  }

  final Future<int> Function() _unsynced;
  late final StreamSubscription<SyncStatus> _sub;
  StreamSubscription<Set<String>>? _tablesSub;

  // Status + table changes arrive in bursts while the engine runs. One count
  // query at a time; a change that lands meanwhile re-runs it once, and a
  // slow older query can never overwrite a newer result.
  bool _reading = false;
  bool _dirty = false;
  SyncStatus? _latest;

  Future<void> _onStatus(SyncStatus s) async {
    _latest = s;
    if (_reading) {
      _dirty = true;
      return;
    }
    _reading = true;
    try {
      do {
        _dirty = false;
        final status = _latest!;
        try {
          final n = await _unsynced();
          if (!isClosed) emit(SyncBadgeState(unsynced: n, status: status));
        } catch (_) {
          // Badge is best-effort; keep the last good count.
        }
      } while (_dirty && !isClosed);
    } finally {
      _reading = false;
    }
  }

  @override
  Future<void> close() async {
    await _sub.cancel();
    await _tablesSub?.cancel();
    return super.close();
  }
}
