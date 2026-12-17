import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/sync/sync_engine.dart';
import 'package:amana_pos/core/sync/sync_flags.dart';
import 'package:amana_pos/features/sync/presentation/bloc/sync_badge_cubit.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Unsynced count + engine phase. Renders nothing with the sync engine off.
/// "Server unreachable" comes from the engine's server ping, not device Wi-Fi.
class SyncBadge extends StatefulWidget {
  const SyncBadge({super.key, this.hideWhenSynced = false});

  /// Drop the "all sent" state. Home sits under the app bar's sync pill,
  /// which already says "Synced"; repeating it was noise.
  final bool hideWhenSynced;

  @override
  State<SyncBadge> createState() => _SyncBadgeState();
}

class _SyncBadgeState extends State<SyncBadge> {
  // Resolved once: a future created in build() restarts on every parent
  // rebuild.
  late final Future<SyncBadgeCubit>? _cubit = kSyncEngineEnabled
      ? getIt.getAsync<SyncBadgeCubit>()
      : null;

  @override
  Widget build(BuildContext context) {
    final cubit = _cubit;
    if (cubit == null) return const SizedBox.shrink();
    return FutureBuilder<SyncBadgeCubit>(
      future: cubit,
      builder: (context, snap) {
        final bloc = snap.data;
        if (bloc == null) return const SizedBox.shrink();
        return BlocBuilder<SyncBadgeCubit, SyncBadgeState>(
          bloc: bloc,
          builder: (context, s) => s.loaded
              ? _Badge(state: s, hideWhenSynced: widget.hideWhenSynced)
              : const SizedBox.shrink(),
        );
      },
    );
  }
}

class _Badge extends StatelessWidget {
  final SyncBadgeState state;
  final bool hideWhenSynced;
  const _Badge({required this.state, required this.hideWhenSynced});

  bool get _isAllSynced =>
      !state.status.needsLogin &&
      !(!state.status.serverReachable && state.unsynced > 0) &&
      state.unsynced == 0 &&
      switch (state.status.phase) {
        SyncPhase.pinging || SyncPhase.pushing || SyncPhase.pulling => false,
        _ => true,
      };

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    if (hideWhenSynced && _isAllSynced) return const SizedBox.shrink();
    final st = state.status;
    final (label, color) = st.needsLogin
        ? (tr.syOxNeedsLogin, ds.color.systemNegativeForegroundPrimary)
        : !st.serverReachable && state.unsynced > 0
        ? (tr.syOxServerUnreachable, ds.color.systemWarningForegroundPrimary)
        : switch (st.phase) {
            SyncPhase.pinging || SyncPhase.pushing || SyncPhase.pulling => (
              tr.syOxSyncing,
              ds.brand.brandForegroundPrimary,
            ),
            _ when state.unsynced > 0 => (
              tr.syOxUnsynced(state.unsynced),
              st.rejected > 0
                  ? ds.color.systemNegativeForegroundPrimary
                  : ds.color.globalForegroundSecondary,
            ),
            _ => (tr.syOxAllSynced, ds.color.systemPositiveForegroundPrimary),
          };
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: ds.space.xs,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: SizedBox.square(dimension: ds.space.xs),
        ),
        Flexible(
          child: DsText.footnote(
            state.unsynced > 0 && label != tr.syOxUnsynced(state.unsynced)
                ? '$label · ${tr.syOxUnsynced(state.unsynced)}'
                : label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            color: color,
          ),
        ),
      ],
    );
  }
}
