import 'package:flutter/widgets.dart';

import '../theme/ds_context.dart';

enum DsScrimLevel { scrim, fade, clear }

class DsScrim extends StatelessWidget {
  const DsScrim({this.level = DsScrimLevel.scrim, this.child, super.key});

  final DsScrimLevel level;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final c = context.ds.color;
    return Container(
      decoration: BoxDecoration(
        color: switch (level) {
          DsScrimLevel.scrim => c.overlayScrim,
          DsScrimLevel.fade => c.overlayScrimFade,
          DsScrimLevel.clear => c.overlayScrimClear,
        },
      ),
      child: child,
    );
  }
}
