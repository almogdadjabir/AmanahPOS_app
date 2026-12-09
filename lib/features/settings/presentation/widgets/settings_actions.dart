import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/core/sync/outbox/outbox_store.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';

bool _confirming = false;

/// Confirms, then signs out through the AuthBloc. A second tap while the
/// first is still checking or asking is ignored.
Future<void> confirmLogout(BuildContext context) async {
  if (_confirming) return;
  _confirming = true;
  try {
    await _confirmLogout(context);
  } finally {
    _confirming = false;
  }
}

Future<void> _confirmLogout(BuildContext context) async {
  final tr = context.tr;
  // Unsynced outbox rows (rejected included) must be resolved first: retry
  // or discard (user-confirmed) on the pending sync screen.
  final unsynced = await getIt<OutboxStore>().unsyncedCount();
  if (unsynced > 0 && context.mounted) {
    final review = await showDsConfirmSheet(
      context,
      title: tr.syOxLogoutTitle,
      message: tr.syOxLogoutBody(unsynced),
      confirmLabel: tr.syOxLogoutReview,
      cancelLabel: tr.cancel,
    );
    if (review && context.mounted) {
      await Navigator.of(context).pushNamed(RouteStrings.pendingSyncScreen);
    }
    return;
  }
  if (!context.mounted) return;
  final confirmed = await showDsConfirmSheet(
    context,
    title: tr.mrSignOutTitle,
    message: tr.mrSignOutBody,
    confirmLabel: tr.mrSignOut,
    cancelLabel: tr.cancel,
    isDestructive: true,
  );

  if (confirmed) {
    getIt<AuthBloc>().add(const OnLogoutEvent());
  }
}
