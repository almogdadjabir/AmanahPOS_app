import 'package:flutter/widgets.dart';

import '../theme/ds_context.dart';

/// Bottom action dock (Charge, Continue, Save): sits under the content and
/// pads for the home indicator and the keyboard-free safe area. No hairline
/// above it — the dock reads as part of the page, not a separate bar.
class DsDock extends StatelessWidget {
  const DsDock({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final bottom = MediaQuery.viewPaddingOf(context).bottom;

    final floating = context.dependOnInheritedWidgetOfExactType<DsDockSurface>() != null;

    return DecoratedBox(
      // A floating dock is see-through: the backdrop behind it does the work.
      decoration: BoxDecoration(color: floating ? null : ds.color.globalBackgroundBase),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          ds.space.md,
          ds.space.sm,
          ds.space.md,
          ds.space.sm + bottom,
        ),
        // A button placed here is meant to always span the dock, whether or
        // not an ancestor happens to stretch it (DsPage/DsScreen's own
        // `dock:` slot does; a dock built inline inside a screen's body may
        // not). Guarantee it here instead of relying on that ancestor.
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}

/// Marks a dock that floats over scrolling content (see `DsPage.floatingDock`).
class DsDockSurface extends InheritedWidget {
  const DsDockSurface({required super.child, super.key});

  @override
  bool updateShouldNotify(DsDockSurface oldWidget) => false;
}
