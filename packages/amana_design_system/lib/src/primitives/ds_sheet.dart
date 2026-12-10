import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../generated/ds_palette.g.dart';
import '../theme/ds_context.dart';
import 'ds_backdrop_perf.dart';
import 'ds_scope.dart';

final Color _sheetTint = DsPalette.gray925.withValues(alpha: 0.5);
const double _sheetBlur = 8;

Future<T?> showDsSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool isDismissible = true,
  ValueListenable<bool>? dismissible,
}) {
  final navigator = Navigator.of(context);
  return navigator.push(
    _DsSheetRoute<T>(
      builder: (sheetContext) => DsSheetScope(
        child: _TapStrip(child: Builder(builder: builder)),
      ),
      isDismissible: isDismissible,
      dismissible: dismissible,
      capturedThemes: InheritedTheme.capture(from: context, to: navigator.context),
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    ),
  );
}

/// Caps a sheet below the status bar, so there is always backdrop to tap.
class _TapStrip extends StatelessWidget {
  const _TapStrip({required this.child});

  final Widget child;

  static const double _height = 56;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => ConstrainedBox(
      constraints: BoxConstraints(maxHeight: box.maxHeight - context.ds.space(_height)),
      child: child,
    ),
  );
}

class _DsSheetRoute<T> extends ModalBottomSheetRoute<T> {
  _DsSheetRoute({
    required super.builder,
    required bool isDismissible,
    this.dismissible,
    super.capturedThemes,
    super.barrierLabel,
  }) : super(
         isDismissible: isDismissible,
         enableDrag: isDismissible,
         isScrollControlled: true,
         useSafeArea: true,
         backgroundColor: Colors.transparent,
         elevation: 0,
         modalBarrierColor: _sheetTint,
       );

  final ValueListenable<bool>? dismissible;

  bool get _open => dismissible?.value ?? true;

  @override
  bool get enableDrag => super.enableDrag && _open;

  @override
  bool get barrierDismissible => super.barrierDismissible && _open;

  @override
  RoutePopDisposition get popDisposition =>
      _open ? super.popDisposition : RoutePopDisposition.doNotPop;

  @override
  void install() {
    super.install();
    dismissible?.addListener(changedExternalState);
  }

  @override
  void dispose() {
    dismissible?.removeListener(changedExternalState);
    super.dispose();
  }

  @override
  Widget buildModalBarrier() {
    final barrier = super.buildModalBarrier();
    DsBackdropPerformance.ensureWatching();
    if (DsBackdropPerformance.degraded) return barrier;

    final progress = animation!;
    return AnimatedBuilder(
      animation: progress,
      child: barrier,
      builder: (_, child) {
        final sigma = _sheetBlur * progress.value;
        return BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: child,
        );
      },
    );
  }
}
