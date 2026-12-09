import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

import '../theme/ds_context.dart';
import '../theme/ds_motion.dart';

class DsMorphOverlay extends StatelessWidget {
  const DsMorphOverlay({
    required this.animation,
    required this.from,
    required this.child,
    this.fromRadius = 20,
    super.key,
  });

  final Animation<double> animation;
  final Rect from;
  final double fromRadius;
  final Widget child;

  static const openDuration = Duration(milliseconds: 520);
  static const closeDuration = Duration(milliseconds: 460);
  static const Curve openCurve = DsMotion.sheet;
  static const Curve closeCurve = Cubic(.4, 0, .2, 1);
  static const double dim = .22;
  static const panelKey = ValueKey('ds-morph-panel');
  static const dimKey = ValueKey('ds-morph-dim');

  static double _seg(double ms, double start, double len) =>
      DsMotion.fade.transform(((ms - start) / len).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final v = animation.value;
        final closing = animation.status == AnimationStatus.reverse;
        final double clip, dimO, bg, panelO;
        if (closing) {
          final ms = (1 - v) * closeDuration.inMilliseconds;
          clip = closeCurve.flipped.transform(v);
          dimO = 1 - _seg(ms, 0, 400);
          bg = 1 - _seg(ms, 0, 300);
          panelO = 1 - _seg(ms, 140, 280);
        } else {
          final ms = v * openDuration.inMilliseconds;
          clip = openCurve.transform(v);
          dimO = _seg(ms, 0, 400);
          bg = _seg(ms, 0, 400);
          panelO = _seg(ms, 0, 160);
        }
        return Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: Opacity(
                key: dimKey,
                opacity: dimO,
                child: const ColoredBox(color: Color.fromRGBO(18, 18, 24, dim)),
              ),
            ),
            ClipPath(
              clipper: _MorphClip(from, clip, fromRadius),
              child: Opacity(
                opacity: panelO,
                child: ColoredBox(
                  key: panelKey,
                  color: Color.lerp(
                    ds.color.globalBackgroundElevated,
                    ds.color.globalBackgroundBase,
                    bg,
                  )!,
                  child: child,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MorphClip extends CustomClipper<Path> {
  _MorphClip(this.from, this.t, this.radius);

  final Rect from;
  final double t, radius;

  @override
  Path getClip(Size size) {
    final r = Rect.lerp(from, Offset.zero & size, t)!;
    return Path()..addRRect(RRect.fromRectAndRadius(r, Radius.circular(lerpDouble(radius, 0, t)!)));
  }

  @override
  bool shouldReclip(_MorphClip old) => old.t != t || old.from != from || old.radius != radius;
}
