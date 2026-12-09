import 'package:flutter/widgets.dart';

import '../generated/ds_primitives.g.dart';
import '../theme/ds_context.dart';
import '../theme/ds_effects.dart';

enum DsSurfaceLevel { base, elevated, muted }

class DsSurface extends StatelessWidget {
  const DsSurface({
    this.level = DsSurfaceLevel.base,
    this.padding,
    this.radius = DsRadius.lg,
    this.ringColor,
    this.shadow = false,
    this.duration,
    this.child,
    super.key,
  });

  final DsSurfaceLevel level;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final Color? ringColor;
  final bool shadow;
  final Duration? duration;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.color;
    final ring = ringColor;
    final shadows = [
      if (shadow) ...DsEffects.shadowDefault(c.shadowDefault),
      if (ring != null) BoxShadow(color: ring, spreadRadius: 2),
    ];
    final decoration = BoxDecoration(
      color: switch (level) {
        DsSurfaceLevel.base => c.globalBackgroundBase,
        DsSurfaceLevel.elevated => c.globalBackgroundElevated,
        DsSurfaceLevel.muted => c.globalBackgroundMuted,
      },
      borderRadius: BorderRadius.circular(ds.space(radius)),
      boxShadow: shadows.isEmpty ? null : shadows,
    );
    final d = duration;
    if (d == null) return Container(padding: padding, decoration: decoration, child: child);
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : d,
      padding: padding,
      decoration: decoration,
      child: child,
    );
  }
}
