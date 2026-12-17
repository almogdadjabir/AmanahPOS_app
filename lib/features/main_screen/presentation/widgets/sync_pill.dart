import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/core/offline/presentation/bloc/offline_status_bloc.dart';
import 'package:flutter/widgets.dart';

class SyncPill extends StatelessWidget {
  const SyncPill({super.key, required this.state});

  final OfflineStatusState state;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final vm = _SyncVM.from(context, state);

    return DsTouchTarget(
      child: DsPressable(
        onPressed: (state.pendingSalesCount > 0 || state.hasFailure)
            ? () => Navigator.of(
                context,
              ).pushNamed(RouteStrings.pendingSyncScreen)
            : null,
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 220),
          curve: DsMotion.fade,
          constraints: BoxConstraints(minHeight: ds.space(40)),
          padding: EdgeInsets.symmetric(horizontal: ds.space.sm),
          decoration: ShapeDecoration(
            color: vm.background,
            shape: StadiumBorder(),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: ds.space.xs,
            children: [
              if (state.isBusy)
                SizedBox.square(
                  dimension: ds.space(12),
                  child: DsSpinner(color: vm.color),
                )
              else if (state.pendingSalesCount > 0)
                DsBadge.count(state.pendingSalesCount, type: vm.badgeType)
              else
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: vm.color,
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox.square(dimension: ds.space(8)),
                ),
              // Shrinks only when a parent actually limits the width; in the
              // app bar (unbounded) it keeps its natural size.
              Flexible(
                child: DsText.caption1(
                  vm.label,
                  color: vm.color,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SyncVM {
  final String label;
  final Color color;
  final Color background;
  final DsBadgeType badgeType;

  const _SyncVM({
    required this.label,
    required this.color,
    required this.background,
    required this.badgeType,
  });

  factory _SyncVM.from(BuildContext context, OfflineStatusState state) {
    final c = context.ds.color;
    final tr = context.tr;

    _SyncVM danger(String label) => _SyncVM(
      label: label,
      color: c.systemNegativeForegroundPrimary,
      background: c.systemNegativeBackgroundSecondary,
      badgeType: DsBadgeType.negative,
    );
    _SyncVM warning(String label) => _SyncVM(
      label: label,
      color: c.systemWarningForegroundPrimary,
      background: c.systemWarningBackgroundSecondary,
      badgeType: DsBadgeType.warning,
    );

    // Nothing known yet: never claim "Synced" before the first real answer.
    if (state.connectionStatus == OfflineConnectionStatus.unknown &&
        state.bootstrapStatus == OfflineBootstrapStatus.initial &&
        state.pendingSalesCount == 0) {
      return _SyncVM(
        label: tr.posStatusChecking,
        color: c.globalForegroundSecondary,
        background: c.globalBackgroundElevated,
        badgeType: DsBadgeType.neutral,
      );
    }
    if (state.isOffline && !state.canUseAppOffline) {
      return danger(tr.posStatusOffline);
    }
    if (state.isOffline && state.canUseAppOffline) {
      return _SyncVM(
        label: tr.posStatusOffline,
        color: c.globalForegroundSecondary,
        background: c.globalBackgroundElevated,
        badgeType: DsBadgeType.neutral,
      );
    }
    if (state.hasFailure) return danger(tr.posStatusSyncIssue);
    if (state.pendingSalesCount > 0) return warning(tr.posStatusPending);
    if (state.isBusy) {
      return _SyncVM(
        label: tr.posStatusSyncing,
        color: c.systemInfoForegroundPrimary,
        background: c.systemInfoBackgroundSecondary,
        badgeType: DsBadgeType.info,
      );
    }
    return _SyncVM(
      label: tr.posStatusSynced,
      color: c.systemPositiveForegroundPrimary,
      background: c.systemPositiveBackgroundSecondary,
      badgeType: DsBadgeType.positive,
    );
  }
}
