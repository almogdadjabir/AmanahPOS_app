import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/ds_context.dart';

class DsSkeletonScope extends StatefulWidget {
  const DsSkeletonScope({required this.child, super.key});

  final Widget child;

  @override
  State<DsSkeletonScope> createState() => _DsSkeletonScopeState();
}

class _DsSkeletonScopeState extends State<DsSkeletonScope> with SingleTickerProviderStateMixin {
  static const Duration _cycle = Duration(milliseconds: 2000);

  // The sweep crosses in the first 80% of the cycle, then rests.
  static const double _sweepShare = 0.8;

  late final AnimationController _controller = AnimationController(vsync: this, duration: _cycle);
  late final Animation<double> _sweep = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, _sweepShare, curve: Curves.easeInOut),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _SkeletonSweep(
    sweep: _sweep,
    animates: !MediaQuery.disableAnimationsOf(context),
    scope: context,
    child: widget.child,
  );
}

class _SkeletonSweep extends InheritedWidget {
  const _SkeletonSweep({
    required this.sweep,
    required this.animates,
    required this.scope,
    required super.child,
  });

  final Animation<double> sweep;
  final bool animates;
  final BuildContext scope;

  @override
  bool updateShouldNotify(_SkeletonSweep old) => sweep != old.sweep || animates != old.animates;
}

class DsSkeleton extends StatelessWidget {
  const DsSkeleton({required this.height, this.width, this.radius, super.key}) : _isCircle = false;

  const DsSkeleton.circle({required double size, super.key})
    : width = size,
      height = size,
      radius = null,
      _isCircle = true;

  const DsSkeleton.line({required this.width, this.height = _lineHeight, super.key})
    : radius = null,
      _isCircle = true;

  final double? width;
  final double height;
  final double? radius;
  final bool _isCircle;

  static const double _lineHeight = 14;

  @override
  Widget build(BuildContext context) {
    final bone = _Bone(this);
    final hasScope = context.dependOnInheritedWidgetOfExactType<_SkeletonSweep>() != null;
    return hasScope ? bone : DsSkeletonScope(child: bone);
  }

  static Offset _originIn(BuildContext bone, BuildContext scope) {
    final box = bone.findRenderObject();
    final scopeBox = scope.findRenderObject();
    if (box is! RenderBox || scopeBox is! RenderBox || !box.attached || !scopeBox.attached) {
      return Offset.zero;
    }
    return box.localToGlobal(Offset.zero, ancestor: scopeBox);
  }
}

class _Bone extends StatelessWidget {
  const _Bone(this.spec);

  final DsSkeleton spec;

  static const double _boneAlpha = 0.08;
  static const double _lightHighlightAlpha = 0.7;
  static const double _darkHighlightAlpha = 0.08;

  static Color _bone(Color foreground) => foreground.withValues(alpha: _boneAlpha);

  static Color _highlight(Color elevated, Color foreground) => elevated.computeLuminance() > 0.5
      ? elevated.withValues(alpha: _lightHighlightAlpha)
      : foreground.withValues(alpha: _darkHighlightAlpha);

  @override
  Widget build(BuildContext context) {
    final sweep = context.dependOnInheritedWidgetOfExactType<_SkeletonSweep>()!;
    final width = spec.width;
    final height = spec.height;
    final radius = spec.radius;
    final isCircle = spec._isCircle;

    final ds = context.ds;
    final w = width == null ? null : ds.space(width);
    final h = ds.space(height);
    final r = isCircle ? math.min(w ?? h, h) / 2 : (radius ?? ds.radius.sm);

    return Semantics(
      excludeSemantics: true,
      child: SizedBox(
        width: w ?? double.infinity,
        height: h,
        child: CustomPaint(
          painter: _BonePainter(
            sweep: sweep.sweep,
            animates: sweep.animates,
            radius: r,
            bone: _bone(ds.color.globalForegroundPrimary),
            highlight: _highlight(
              ds.color.globalBackgroundElevated,
              ds.color.globalForegroundPrimary,
            ),
            origin: () => DsSkeleton._originIn(context, sweep.scope),
            scopeSize: () => sweep.scope.size ?? Size.zero,
          ),
        ),
      ),
    );
  }
}

class _BonePainter extends CustomPainter {
  _BonePainter({
    required this.sweep,
    required this.animates,
    required this.radius,
    required this.bone,
    required this.highlight,
    required this.origin,
    required this.scopeSize,
  }) : super(repaint: animates ? sweep : null);

  final Animation<double> sweep;
  final bool animates;
  final double radius;
  final Color bone;
  final Color highlight;
  final ValueGetter<Offset> origin;
  final ValueGetter<Size> scopeSize;

  static const double _bandWidth = 160;
  static const double _tilt = math.pi / 12;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    canvas.drawRRect(rrect, Paint()..color = bone);
    if (!animates) return;

    final scope = scopeSize();
    final at = origin();
    final travel = scope.width + _bandWidth * 2;
    final centre = sweep.value * travel - _bandWidth - at.dx;
    final band = Rect.fromLTWH(centre - _bandWidth / 2, -at.dy, _bandWidth, scope.height);

    final shader = LinearGradient(
      colors: [highlight.withValues(alpha: 0), highlight, highlight.withValues(alpha: 0)],
      transform: const GradientRotation(_tilt),
    ).createShader(band);

    canvas.drawRRect(rrect, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_BonePainter old) =>
      old.animates != animates ||
      old.radius != radius ||
      old.bone != bone ||
      old.highlight != highlight;
}

class DsSkeletonText extends StatelessWidget {
  const DsSkeletonText({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shimmer = _TextShimmer(child);
    final hasScope = context.dependOnInheritedWidgetOfExactType<_SkeletonSweep>() != null;
    return hasScope ? shimmer : DsSkeletonScope(child: shimmer);
  }
}

class _TextShimmer extends StatelessWidget {
  const _TextShimmer(this.child);

  final Widget child;

  static const double _baseAlpha = 0.25;
  static const double _peakAlpha = 0.7;
  static const double _bandWidth = 160;
  static const double _tilt = math.pi / 12;

  @override
  Widget build(BuildContext context) {
    final sweep = context.dependOnInheritedWidgetOfExactType<_SkeletonSweep>()!;

    final foreground = context.ds.color.globalForegroundPrimary;
    final base = foreground.withValues(alpha: _baseAlpha);
    final peak = foreground.withValues(alpha: _peakAlpha);

    final text = Semantics(excludeSemantics: true, child: child);
    if (!sweep.animates) {
      return ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) => LinearGradient(colors: [base, base]).createShader(bounds),
        child: text,
      );
    }

    return AnimatedBuilder(
      animation: sweep.sweep,
      child: text,
      builder: (context, child) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) {
          final scope = sweep.scope.size ?? bounds.size;
          final at = DsSkeleton._originIn(context, sweep.scope);
          final travel = scope.width + _bandWidth * 2;
          final centre = sweep.sweep.value * travel - _bandWidth - at.dx;
          final band = Rect.fromLTWH(centre - _bandWidth / 2, -at.dy, _bandWidth, scope.height);
          return LinearGradient(
            colors: [base, peak, base],
            transform: const GradientRotation(_tilt),
          ).createShader(band);
        },
        child: child,
      ),
    );
  }
}
