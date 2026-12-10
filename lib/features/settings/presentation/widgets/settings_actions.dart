import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/core/sync/outbox/outbox_store.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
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
  final confirmed = await showDsActionSheet(
    context,
    message: tr.mrSignOutBody,
    actionLabel: tr.mrSignOut,
    cancelLabel: tr.cancel,
    isDestructive: true,
  );

  if (confirmed && context.mounted) await _signOut(context);
}

/// Signs out behind a blocking HUD, and says why when the bloc refuses.
Future<void> _signOut(BuildContext context) async {
  final auth = getIt<AuthBloc>();
  final tr = context.tr;
  final hud = showDsProgressHud(context, label: tr.mrSigningOut);
  // The HUD blocks everything, so a lost answer must not leave it up. Far
  // longer than any step of a logout.
  const patience = Duration(seconds: 45);
  try {
    // The bloc drops a logout that arrives during a profile refresh.
    if (auth.state.authStatus == AuthStatus.loading) {
      await auth.stream
          .firstWhere((s) => s.authStatus != AuthStatus.loading)
          .timeout(patience);
    }
    // Only a logout returns to the initial state.
    final done = auth.stream
        .firstWhere(
          (s) =>
              s.authStatus == AuthStatus.failure ||
              s.authStatus == AuthStatus.initial,
        )
        .timeout(patience);
    auth.add(const OnLogoutEvent());
    final result = await done;
    final error = result.responseError;
    if (result.authStatus == AuthStatus.failure && error != null) {
      GlobalSnackBar.showError(message: error);
    }
  } on TimeoutException {
    GlobalSnackBar.showError(message: tr.authLogoutFailed);
  } finally {
    hud.close();
  }
}
