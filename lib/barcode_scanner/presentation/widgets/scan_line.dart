import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/widgets.dart';

class ScanLine extends StatelessWidget {
  static const double scanHeight = 180;
  static const double horizontalPadding = 30;

  final Animation<double> animation;

  const ScanLine({super.key, required this.animation});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final ds = context.ds;
        final accent = ds.color.systemPositiveBackgroundPrimary;
        final size = MediaQuery.sizeOf(context);

        final scanWidth = size.width * 0.78;
        final left = (size.width - scanWidth) / 2;
        final top = (size.height - scanHeight) / 2;

        final minY = top + 32;
        final maxY = top + scanHeight - 32;
        final currentY = minY + ((maxY - minY) * animation.value);

        return Positioned(
          left: left + horizontalPadding,
          top: currentY,
          width: scanWidth - (horizontalPadding * 2),
          child: IgnorePointer(
            child: Container(
              height: ds.space(3.5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(ds.radius.full),
                gradient: LinearGradient(
                  colors: [
                    accent.withValues(alpha: DsOpacity.o0),
                    accent,
                    accent.withValues(alpha: DsOpacity.o0),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: DsOpacity.o60),
                    blurRadius: ds.space(18),
                    spreadRadius: ds.space.xs2 / 2,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
