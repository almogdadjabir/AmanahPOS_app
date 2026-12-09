import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../generated/ds_primitives.g.dart';
import '../theme/ds_context.dart';
import '../theme/ds_strings.dart';

class DsSpinner extends StatefulWidget {
  const DsSpinner({this.color, this.strokeWidth = _strokeWidth, super.key});

  final Color? color;
  final double strokeWidth;

  static const double _strokeWidth = 2;
  static const Duration _turn = Duration(milliseconds: 900);
  static const double _sweep = math.pi * 1.5;
  static const double _size = 24;

  @override
  State<DsSpinner> createState() => _DsSpinnerState();
}

class _DsSpinnerState extends State<DsSpinner> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: DsSpinner._turn,
  );

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    if (still) {
      _ctrl.stop();
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat();
    }

    final color = widget.color ?? context.ds.color.globalForegroundPrimary;

    final spinner = RepaintBoundary(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) => CustomPaint(
          painter: _ArcPainter(
            turns: still ? 0 : _ctrl.value,
            color: color,
            strokeWidth: widget.strokeWidth,
          ),
          size: Size.infinite,
        ),
      ),
    );

    // A size of its own: the painter has none and would otherwise fill the
    // screen. A caller's tight constraints still win.
    return Semantics(
      liveRegion: true,
      label: DsStringsScope.of(context).loading,
      child: SizedBox.square(dimension: context.ds.space(DsSpinner._size), child: spinner),
    );
  }
}

class _ArcPainter extends CustomPainter {
  const _ArcPainter({required this.turns, required this.color, required this.strokeWidth});

  final double turns;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final edge = math.min(size.width, size.height);
    if (edge <= strokeWidth) return;

    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: (edge - strokeWidth) / 2,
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
        turns * math.pi * 2,
        DsSpinner._sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = strokeWidth
          ..color = color,
      );
  }

  @override
  bool shouldRepaint(_ArcPainter old) =>
      old.turns != turns || old.color != color || old.strokeWidth != strokeWidth;
}
