import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

import '../theme/ds_motion.dart';

class DsRise extends StatelessWidget {
  const DsRise({
    required this.revealed,
    required this.child,
    this.delay = Duration.zero,
    this.dy = 18,
    this.scale = 1,
    this.curve = DsMotion.spring,
    this.duration = const Duration(milliseconds: 600),
    this.fadeDuration = const Duration(milliseconds: 350),
    this.reverseCurve = DsMotion.spring,
    this.reverseDuration = const Duration(milliseconds: 600),
    this.reverseFadeDuration = const Duration(milliseconds: 350),
    super.key,
  });

  final bool revealed;
  final Widget child;
  final Duration delay;
  final double dy;
  final double scale;
  final Curve curve;
  final Duration duration;
  final Duration fadeDuration;
  final Curve reverseCurve;
  final Duration reverseDuration;
  final Duration reverseFadeDuration;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final d = revealed && !still ? delay.inMicroseconds : 0;
    final fade = still ? 0 : (revealed ? fadeDuration : reverseFadeDuration).inMicroseconds;
    final move = still ? 0 : (revealed ? duration : reverseDuration).inMicroseconds;
    Curve iv(int dur, Curve c) => d + dur == 0 ? c : Interval(d / (d + dur), 1, curve: c);
    final end = revealed ? 1.0 : 0.0;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: end),
      duration: Duration(microseconds: d + fade),
      curve: iv(fade, DsMotion.fade),
      builder: (_, o, child) => Opacity(opacity: o.clamp(0.0, 1.0), child: child),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: end),
        duration: Duration(microseconds: d + move),
        curve: iv(move, revealed ? curve : reverseCurve),
        builder: (_, t, child) {
          final s = lerpDouble(scale, 1, t)!;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..translateByDouble(0, dy * (1 - t), 0, 1)
              ..scaleByDouble(s, s, 1, 1),
            child: child,
          );
        },
        child: child,
      ),
    );
  }
}
