import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/ds_context.dart';
import '../theme/ds_strings.dart';

class DsDotLoader extends StatefulWidget {
  const DsDotLoader({
    this.size = _size,
    this.color,
    this.trackColor,
    this.semanticLabel,
    super.key,
  });

  final double size;
  final Color? color;
  final Color? trackColor;
  final String? semanticLabel;
  static const double _size = 72;

  static const double _boxWidth = 103;
  static const double _boxHeight = 72;
  static const double _firstSlot = 16.5;
  static const double _slotGap = 35;
  static const double _restRadius = 7.5;
  static const double _heroRadius = 13.5;

  static const int _slots = 3;
  static const Duration _step = Duration(milliseconds: 800);

  @override
  State<DsDotLoader> createState() => _DsDotLoaderState();
}

class _DsDotLoaderState extends State<DsDotLoader> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: DsDotLoader._step,
  );

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final still = MediaQuery.disableAnimationsOf(context);

    if (still) {
      _ctrl.stop();
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat();
    }

    final height = ds.space(widget.size);
    final width = height * DsDotLoader._boxWidth / DsDotLoader._boxHeight;

    return Semantics(
      liveRegion: true,
      label: widget.semanticLabel ?? DsStringsScope.of(context).loading,
      child: SizedBox(
        width: width,
        height: height,
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) => CustomPaint(
              painter: _DotsPainter(
                phase: still ? 0 : _ctrl.value,
                color: widget.color ?? ds.brand.brandBackgroundPrimary,
                trackColor: widget.trackColor ?? ds.color.globalBackgroundMuted,
              ),
              size: Size(width, height),
            ),
          ),
        ),
      ),
    );
  }
}

class _DotsPainter extends CustomPainter {
  const _DotsPainter({required this.phase, required this.color, required this.trackColor});

  final double phase;
  final Color color;
  final Color trackColor;

  static double _clamp01(double value) => value < 0 ? 0 : (value > 1 ? 1 : value);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..scale(size.height / DsDotLoader._boxHeight);

    final paint = Paint()..isAntiAlias = true;

    for (var index = 0; index <= DsDotLoader._slots; index++) {
      final slot = ((index + phase) % (DsDotLoader._slots + 1)) - 1;

      final presence = Curves.easeInOut.transform(
        math.min(_clamp01(slot + 1), _clamp01(DsDotLoader._slots - slot)),
      );
      if (presence <= 0) continue;

      final bloom = Curves.easeInOut.transform(math.max(0.0, 1 - (slot - 1).abs()));

      final radius =
          (DsDotLoader._restRadius + (DsDotLoader._heroRadius - DsDotLoader._restRadius) * bloom) *
          presence;

      paint.color = Color.lerp(trackColor, color, bloom)!.withValues(alpha: presence);

      canvas.drawCircle(
        Offset(DsDotLoader._firstSlot + DsDotLoader._slotGap * slot, DsDotLoader._boxHeight / 2),
        radius,
        paint,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_DotsPainter old) =>
      old.phase != phase || old.color != color || old.trackColor != trackColor;
}
