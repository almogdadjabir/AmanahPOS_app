import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Asks "close the app?" when back is pressed on the root screen, instead of
/// dropping the app into the background.
class ExitConfirmScope extends StatelessWidget {
  const ExitConfirmScope({required this.child, super.key});

  final Widget child;

  static const _app = MethodChannel('amana_pos/app');

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _askToClose(context);
      },
      child: child,
    );
  }

  Future<void> _askToClose(BuildContext context) async {
    final tr = context.tr;
    final close = await showDsConfirmSheet(
      context,
      title: tr.exitAppTitle,
      confirmLabel: tr.yes,
      cancelLabel: tr.no,
    );
    if (!close) return;

    // Android needs the native call: see MainActivity.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await _app.invokeMethod<void>('exit');
    } else {
      await SystemNavigator.pop();
    }
  }
}
