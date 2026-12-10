import 'package:flutter/material.dart';

import '../theme/ds_context.dart';
import 'ds_bottom_nav_backdrop.dart';

/// Bottom action dock (Charge, Continue, Save): pads for the home indicator.
/// It paints no fill of its own; [DsDockLayout] puts the bottom bar's blur
/// behind it, so place it through a page's `dock:` slot or that layout.
class DsDock extends StatelessWidget {
  const DsDock({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final bottom = MediaQuery.viewPaddingOf(context).bottom;

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        ds.space.md,
        ds.space.sm,
        ds.space.md,
        ds.space.sm + bottom,
      ),
      // A button placed here is meant to always span the dock, whether or
      // not an ancestor happens to stretch it.
      child: SizedBox(width: double.infinity, child: child),
    );
  }
}

/// [body] with [dock] floating over its bottom edge on the bottom bar's blur.
///
/// The body runs under the dock and reads the dock's height as
/// `MediaQuery.paddingOf(context).bottom`: a scroll view with its own padding
/// must add that after its last row. The keyboard is the outer scaffold's job.
class DsDockLayout extends StatelessWidget {
  const DsDockLayout({required this.body, required this.dock, super.key});

  final Widget body;
  final Widget dock;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    resizeToAvoidBottomInset: false,
    extendBody: true,
    body: body,
    // A Scaffold measures the dock and hands its height to the body.
    bottomNavigationBar: DsBottomNavBackdrop(child: dock),
  );
}
