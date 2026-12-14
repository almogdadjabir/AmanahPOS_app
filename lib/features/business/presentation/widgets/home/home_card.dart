import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/widgets.dart';

/// Home surface: an elevated card with the design system's soft shadow.
class HomeCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const HomeCard({super.key, required this.child, this.padding});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final radius = BorderRadius.circular(ds.radius.xl2);

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: ds.color.globalBackgroundElevated,
        shadows: DsEffects.shadowDefault(ds.color.shadowDefault),
        shape: DsShape.adaptive(borderRadius: radius),
      ),
      child: DsClip(
        borderRadius: radius,
        child: padding == null
            ? child
            : Padding(padding: padding!, child: child),
      ),
    );
  }
}

/// Small section title above a card.
class HomeSectionLabel extends StatelessWidget {
  final String title;

  const HomeSectionLabel(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: ds.space.md,
        end: ds.space.md,
        top: ds.space.lg,
        bottom: ds.space.xs,
      ),
      child: DsText.footnote(title, color: ds.color.globalForegroundTertiary),
    );
  }
}

/// Hairline between rows, inset from the start.
class HomeHairline extends StatelessWidget {
  final double indent;

  const HomeHairline({super.key, this.indent = 0});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsetsDirectional.only(start: indent),
      child: const DsDivider(),
    );
  }
}
