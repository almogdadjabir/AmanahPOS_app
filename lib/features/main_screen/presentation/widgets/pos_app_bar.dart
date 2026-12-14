import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/core/offline/presentation/bloc/offline_status_bloc.dart';
import 'package:amana_pos/features/business/presentation/widgets/business_brand.dart';
import 'package:amana_pos/features/main_screen/presentation/widgets/location_chip.dart';
import 'package:amana_pos/features/main_screen/presentation/widgets/notification_button.dart';
import 'package:amana_pos/features/main_screen/presentation/widgets/sync_pill.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/features/shifts/presentation/shift_chip.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The row inside the tab shell's bar: location, shift, sync state, alerts.
class PosAppBar extends StatelessWidget {
  const PosAppBar({super.key});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Row(
      spacing: ds.space.xs,
      children: [
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            // The business list is the freshest copy (an edit lands there
            // first); the sign-in's default business is only the fallback.
            child: Builder(
              builder: (context) {
                final business = watchBusiness(context);
                return BlocBuilder<PosBloc, PosState>(
                  buildWhen: (p, c) =>
                      p.selectedShopId != c.selectedShopId ||
                      p.selectedShopName != c.selectedShopName,
                  builder: (context, posState) {
                    return LocationChip(
                      business: business,
                      selectedShopId: posState.selectedShopId,
                    );
                  },
                );
              },
            ),
          ),
        ),
        const ShiftChip(),
        BlocBuilder<OfflineStatusBloc, OfflineStatusState>(
          bloc: getIt<OfflineStatusBloc>(),
          buildWhen: (p, c) =>
              p.connectionStatus != c.connectionStatus ||
              p.bootstrapStatus != c.bootstrapStatus ||
              p.salesSyncStatus != c.salesSyncStatus ||
              p.pendingSalesCount != c.pendingSalesCount,
          builder: (context, state) => SyncPill(state: state),
        ),
        BlocSelector<AuthBloc, AuthState, bool>(
          // The server sends stock and expiry alerts to both.
          selector: (s) => s.permissions.isOwner || s.permissions.isManager,
          builder: (context, getsAlerts) {
            if (!getsAlerts) return const SizedBox.shrink();
            return const NotificationButton();
          },
        ),
      ],
    );
  }
}
