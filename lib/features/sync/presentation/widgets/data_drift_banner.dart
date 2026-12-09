import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/sync/db_change_notifier.dart';
import 'package:amana_pos/core/sync/sync_schema.dart';
import 'package:amana_pos/core/sync/sync_scope.dart';
import 'package:amana_pos/core/sync/sync_state_store.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Pure view: shown only to the owner while the checksum self-audit reports
/// `drift` (local totals still differ from the server after a repair).
class DataDriftBannerView extends StatelessWidget {
  const DataDriftBannerView({
    super.key,
    required this.isOwner,
    required this.state,
  });

  final bool isOwner;
  final AuditState? state;

  @override
  Widget build(BuildContext context) {
    if (!isOwner || state == null || !state!.isDrift) {
      return const SizedBox.shrink();
    }
    final tr = context.tr;
    return Padding(
      padding: EdgeInsets.only(bottom: context.ds.space.md),
      child: DsInlineAlert.warning(
        title: tr.shDataDriftTitle,
        message: tr.shDataDriftBody,
      ),
    );
  }
}

/// Wires [DataDriftBannerView] to the persisted audit state of the signed-in
/// scope; re-reads on every `sync_state` table change. Best-effort: any
/// failure shows nothing.
class DataDriftBanner extends StatefulWidget {
  const DataDriftBanner({super.key});

  @override
  State<DataDriftBanner> createState() => _DataDriftBannerState();
}

class _DataDriftBannerState extends State<DataDriftBanner> {
  AuditState? _state;
  StreamSubscription<Set<String>>? _sub;

  @override
  void initState() {
    super.initState();
    _load();
    try {
      _sub = getIt<DbChangeNotifier>().changes.listen((t) {
        if (t.contains(SyncTables.syncState)) _load();
      });
    } catch (_) {}
  }

  // Only the newest read may touch the screen: sync_state changes fire
  // constantly during a sync and an older, slower read must not win.
  int _gen = 0;

  Future<void> _load() async {
    final gen = ++_gen;
    AuditState? next;
    try {
      final scope = SyncScope.current;
      next = scope == null
          ? null
          : await getIt<SyncStateStore>().forScope(scope).auditState();
    } catch (_) {
      // Never keep another scope's drift on screen.
      next = null;
    }
    if (!mounted || gen != _gen) return;
    // Rebuild only when what the banner shows changed.
    final same =
        (next == null && _state == null) ||
        (next != null &&
            _state != null &&
            next.status == _state!.status &&
            next.at == _state!.at);
    if (!same) setState(() => _state = next);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // No AuthBloc above (a bare test tree) = not an owner = nothing shown.
    var isOwner = false;
    try {
      // select: rebuild only when ownership flips, not on every auth state.
      isOwner = context.select<AuthBloc, bool>(
        (b) => b.state.permissions.isOwner,
      );
    } catch (_) {}
    return DataDriftBannerView(isOwner: isOwner, state: _state);
  }
}
