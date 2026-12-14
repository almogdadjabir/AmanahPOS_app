import 'package:flutter/widgets.dart';

/// Set by [DsShell] around its tab content. A tab root is already named by the
/// bottom bar and sits under the shell's own bar, so [DsPage] adds no second
/// bar and [DsLargeTitle] drops its title there. The same screen pushed as its
/// own route has no scope and keeps both.
class DsShellScope extends InheritedWidget {
  const DsShellScope({required super.child, super.key});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DsShellScope>() != null;

  @override
  bool updateShouldNotify(DsShellScope oldWidget) => false;
}

/// A tab page's trailing control. With no bar of its own to hold it, the
/// page hands it to the [DsLargeTitle] below.
class DsPageActions extends InheritedWidget {
  const DsPageActions({required this.trailing, required super.child, super.key});

  final Widget? trailing;

  static Widget? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DsPageActions>()?.trailing;

  @override
  bool updateShouldNotify(DsPageActions oldWidget) => trailing != oldWidget.trailing;
}

/// Set by [showDsSheet]. A sheet is already the raised surface, so lists and
/// form groups in it are flat (no card, shadow or border) and controls (fields,
/// chips, grouped cards) take `DsLayers.elevatedFill`, one step off the sheet,
/// instead of a border.
class DsSheetScope extends InheritedWidget {
  const DsSheetScope({required super.child, super.key});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DsSheetScope>() != null;

  @override
  bool updateShouldNotify(DsSheetScope oldWidget) => false;
}
