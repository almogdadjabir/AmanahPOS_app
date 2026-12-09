import 'dart:math' as math;
import 'ds_plain_icon.dart';

import 'package:flutter/widgets.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../generated/ds_primitives.g.dart';
import '../theme/ds_context.dart';
import '../theme/ds_strings.dart';

enum DsConfirmationOutcome { success, failure }

class DsConfirmationBadge extends StatefulWidget {
  const DsConfirmationBadge({
    required this.outcome,
    this.semanticLabel,
    this.size = _size,
    super.key,
  });

  final DsConfirmationOutcome? outcome;
  final String? semanticLabel;
  final double size;

  static const double _size = 72;
  static const Duration settleDuration = Duration(milliseconds: 800);
  static const Duration _spinDuration = Duration(milliseconds: 1200);

  static const double _discFraction = 84 / 100;
  static const double _glyphFraction = 50 / 100;
  static const double _ringStroke = 4 / 100;

  @override
  State<DsConfirmationBadge> createState() => _DsConfirmationBadgeState();
}

class _DsConfirmationBadgeState extends State<DsConfirmationBadge> with TickerProviderStateMixin {
  late final AnimationController _settle = AnimationController(
    vsync: this,
    duration: DsConfirmationBadge.settleDuration,
  );
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: DsConfirmationBadge._spinDuration,
  );

  late final Animation<double> _ringFade = Tween<double>(begin: 1, end: 0).animate(
    CurvedAnimation(
      parent: _settle,
      curve: const Interval(0, 0.3, curve: Curves.easeOut),
    ),
  );

  late final Animation<double> _discScale =
      TweenSequence<double>([
        TweenSequenceItem(
          tween: Tween<double>(begin: 1, end: 1.15).chain(CurveTween(curve: Curves.easeOut)),
          weight: 40,
        ),
        TweenSequenceItem(
          tween: Tween<double>(begin: 1.15, end: 1).chain(CurveTween(curve: Curves.elasticOut)),
          weight: 60,
        ),
      ]).animate(
        CurvedAnimation(
          parent: _settle,
          curve: const Interval(0.2, 1, curve: Curves.easeInOut),
        ),
      );

  late final Animation<double> _glyphScale = Tween<double>(begin: 0, end: 1).animate(
    CurvedAnimation(
      parent: _settle,
      curve: const Interval(0.4, 0.8, curve: Curves.elasticOut),
    ),
  );

  late final Animation<double> _glyphFade = Tween<double>(begin: 0, end: 1).animate(
    CurvedAnimation(
      parent: _settle,
      curve: const Interval(0.3, 0.6, curve: Curves.easeIn),
    ),
  );

  @override
  void initState() {
    super.initState();
    if (widget.outcome == null) {
      _spin.repeat();
    } else {
      _settle.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(DsConfirmationBadge old) {
    super.didUpdateWidget(old);
    if (widget.outcome == old.outcome) return;

    if (widget.outcome == null) {
      _settle.reset();
      _spin.repeat();
    } else {
      _spin.stop();
      _settle.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _settle.dispose();
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final outcome = widget.outcome;
    final still = MediaQuery.disableAnimationsOf(context);

    if (still) {
      _spin.stop();
      if (outcome != null) _settle.value = 1;
    } else if (outcome == null && !_spin.isAnimating) {
      _spin.repeat();
    }

    final color = outcome == DsConfirmationOutcome.failure
        ? ds.color.systemNegativeForegroundPrimary
        : ds.brand.brandForegroundPrimary;

    final edge = ds.space(widget.size);
    final disc = edge * DsConfirmationBadge._discFraction;
    final glyph = edge * DsConfirmationBadge._glyphFraction;

    final strings = DsStringsScope.of(context);

    return Semantics(
      liveRegion: true,
      label:
          widget.semanticLabel ??
          switch (outcome) {
            null => strings.loading,
            DsConfirmationOutcome.success => strings.alertPositive,
            DsConfirmationOutcome.failure => strings.alertNegative,
          },
      child: SizedBox.square(
        dimension: edge,
        child: AnimatedBuilder(
          animation: Listenable.merge([_settle, _spin]),
          builder: (context, _) {
            final ringOpacity = outcome == null ? 1.0 : _ringFade.value;

            return Stack(
              alignment: Alignment.center,
              children: [
                if (ringOpacity > 0)
                  Opacity(
                    opacity: ringOpacity,
                    child: Transform.rotate(
                      angle: _spin.value * 2 * math.pi,
                      child: CustomPaint(
                        size: Size.square(edge),
                        painter: _RingPainter(
                          color: color,
                          strokeWidth: edge * DsConfirmationBadge._ringStroke,
                        ),
                      ),
                    ),
                  ),
                Transform.scale(
                  scale: outcome == null ? 1 : _discScale.value,
                  child: Container(
                    width: disc,
                    height: disc,
                    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                    child: outcome == null
                        ? null
                        : Opacity(
                            opacity: _glyphFade.value,
                            child: Transform.scale(
                              scale: _glyphScale.value,
                              child: DsPlainIcon(
                                outcome == DsConfirmationOutcome.success
                                    ? PhosphorIconsBold.check
                                    : PhosphorIconsBold.x,
                                size: glyph,
                                color: ds.color.globalForegroundOnAccent,
                              ),
                            ),
                          ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.color, required this.strokeWidth});

  final Color color;
  final double strokeWidth;

  static const double _sweep = math.pi * 0.6;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: (math.min(size.width, size.height) - strokeWidth) / 2,
    );

    canvas
      ..drawArc(
        rect,
        0,
        math.pi * 2,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..color = color.withValues(alpha: DsOpacity.o30),
      )
      ..drawArc(
        rect,
        -math.pi / 2,
        _sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = strokeWidth
          ..color = color,
      );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.color != color || old.strokeWidth != strokeWidth;
}
