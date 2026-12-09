import 'package:flutter/widgets.dart';

import '../theme/ds_context.dart';
import 'ds_divider.dart';

/// Bottom action dock (Charge, Continue, Save): sits under the content, pads
/// for the home indicator and the keyboard-free safe area, and draws a
/// hairline on top so scrolled content reads as passing behind it.
class DsDock extends StatelessWidget {
  const DsDock({required this.child, this.hasDivider = true, super.key});

  final Widget child;
  final bool hasDivider;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final bottom = MediaQuery.viewPaddingOf(context).bottom;

    return DecoratedBox(
      decoration: BoxDecoration(color: ds.color.globalBackgroundBase),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasDivider) const DsDivider(),
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              ds.space.md,
              ds.space.sm,
              ds.space.md,
              ds.space.sm + bottom,
            ),
            child: child,
          ),
        ],
      ),
    );
  }
}
