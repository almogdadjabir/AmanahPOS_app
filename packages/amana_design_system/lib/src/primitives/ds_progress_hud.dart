import 'package:flutter/material.dart';

import '../generated/ds_palette.g.dart';
import '../theme/ds_context.dart';
import '../theme/ds_layers.dart';
import 'ds_spinner.dart';
import 'ds_text.dart';

/// Closes the HUD opened by [showDsProgressHud].
class DsProgressHudHandle {
  DsProgressHudHandle._(this._navigator, this._route);

  final NavigatorState _navigator;
  final Route<void> _route;

  /// Safe to call twice, or after the app already cleared the route.
  void close() {
    if (_navigator.mounted && _route.isActive) _navigator.removeRoute(_route);
  }
}

/// A centred spinner card for work the user must wait out. Taps and back are
/// blocked until [DsProgressHudHandle.close].
DsProgressHudHandle showDsProgressHud(BuildContext context, {required String label}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final route = RawDialogRoute<void>(
    barrierDismissible: false,
    barrierColor: DsPalette.gray925.withValues(alpha: 0.4),
    pageBuilder: (context, _, _) {
      final ds = context.ds;
      return PopScope(
        canPop: false,
        child: Center(
          child: Material(
            color: ds.color.globalBackgroundElevated,
            shape: DsShape.adaptive(borderRadius: BorderRadius.circular(ds.radius.xl3)),
            child: Semantics(
              liveRegion: true,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: ds.space.xl, vertical: ds.space.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: ds.space.sm,
                  children: [
                    SizedBox(width: ds.space(32), height: ds.space(32), child: const DsSpinner()),
                    DsText.body(label, align: TextAlign.center),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
  navigator.push(route);
  return DsProgressHudHandle._(navigator, route);
}
