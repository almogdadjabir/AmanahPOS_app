import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:flutter/widgets.dart';

/// Ported from Baraka: a thin 96 x 3 track with a short segment that sweeps
/// back and forth, so people can see the app is working. Holds still when the
/// system asks to reduce motion.
class SplashProgress extends StatefulWidget {
  const SplashProgress({super.key});

  static const trackWidth = 96.0;
  static const trackHeight = 3.0;
  static const segmentWidth = 32.0;

  @override
  State<SplashProgress> createState() => _SplashProgressState();
}

class _SplashProgressState extends State<SplashProgress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: DsDuration.sweep,
  );

  bool _animating = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shouldAnimate =
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (shouldAnimate == _animating) return;
    _animating = shouldAnimate;
    if (shouldAnimate) {
      _controller.repeat();
    } else {
      _controller
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final color = ds.brand.brandBackgroundPrimary;
    final track = color.withValues(alpha: DsOpacity.o20);
    final segment = color.withValues(alpha: DsOpacity.o90);
    final height = ds.space(SplashProgress.trackHeight);
    final radius = BorderRadius.circular(height);

    return Semantics(
      label: context.tr.commonLoading,
      liveRegion: true,
      child: SizedBox(
        width: ds.space(SplashProgress.trackWidth),
        height: height,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: track,
            shape: DsShape.adaptive(borderRadius: radius),
          ),
          child: DsClip(
            borderRadius: radius,
            child: _animating
                ? AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) => Align(
                      alignment: Alignment(_offset(_controller.value), 0),
                      child: _Segment(color: segment),
                    ),
                  )
                : Align(child: _Segment(color: segment)),
          ),
        ),
      ),
    );
  }

  double _offset(double t) {
    final sweep = t < 0.5 ? t * 2 : (1 - t) * 2;
    return DsMotion.fade.transform(sweep) * 2 - 1;
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final height = ds.space(SplashProgress.trackHeight);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: color,
        shape: DsShape.adaptive(borderRadius: BorderRadius.circular(height)),
      ),
      child: SizedBox(
        width: ds.space(SplashProgress.segmentWidth),
        height: height,
      ),
    );
  }
}
