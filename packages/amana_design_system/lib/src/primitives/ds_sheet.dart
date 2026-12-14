import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/ds_context.dart';
import 'ds_backdrop_perf.dart';
import 'ds_scope.dart';

const Color _sheetTint = Color(0x59000000);
const double _sheetBlur = 8;

/// How tall a sheet may grow. [large] is the full height below the status
/// bar; [medium] caps it at about half the screen (a picker, a short form).
enum DsSheetDetent { medium, large }

Future<T?> showDsSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool isDismissible = true,
  ValueListenable<bool>? dismissible,
  DsSheetDetent detent = DsSheetDetent.large,
}) {
  final navigator = Navigator.of(context);
  return navigator.push(
    _DsSheetRoute<T>(
      builder: (sheetContext) => DsSheetScope(
        child: _TapStrip(
          detent: detent,
          child: Builder(builder: builder),
        ),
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
  const _TapStrip({required this.child, required this.detent});

  final Widget child;
  final DsSheetDetent detent;

  static const double _height = 56;
  static const double _mediumFraction = 0.55;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: switch (detent) {
          DsSheetDetent.large => box.maxHeight - context.ds.space(_height),
          DsSheetDetent.medium => box.maxHeight * _mediumFraction,
        },
      ),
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
