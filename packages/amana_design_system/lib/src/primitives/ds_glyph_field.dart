import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../theme/ds_context.dart';
import 'ds_backdrop_perf.dart';
import 'ds_glyph_orbit_data.dart';
import 'ds_glyph_sprite.dart';
import 'ds_status_field_data.dart';

/// How the field moves.
enum DsGlyphFieldMotion {
  /// The status-screen ring: glyphs pulse outward from the centre.
  wave,

  /// The home-screen pattern: glyphs swirl around the centre while spinning.
  orbit,
}

/// Viewport mapping for the exported Figma glyph field.
///
/// The pattern is 440 glyphs laid out inside a 644 box on a 402 frame. Both
/// [DsGlyphField] and [DsStatusView] measure against this, so the wave and the
/// background stay identical — they are the same Figma asset.
abstract final class DsGlyphFieldGeometry {
  static const double figmaBox = 644;
  static const double figmaFrameWidth = 402;
  static const double boxToViewport = figmaBox / figmaFrameWidth;

  static const double patternOpacity = kPatternOpacity;
  static const double staticOpacity = kPeakOpacity;

  static int get count => glyphCount;

  static double dx(int i) => kGlyphGeometry[i * 3] / 10 / figmaBox;
  static double dy(int i) => kGlyphGeometry[i * 3 + 1] / 10 / figmaBox;
  static double size(int i) => kGlyphGeometry[i * 3 + 2] / 10 / figmaBox;
}

// Laid-out glyph painters, bucketed by size and alpha so a frame reuses them
// instead of laying out 440 paragraphs.
class DsGlyphCache {
  static final Map<int, TextPainter> _entries = {};

  static const int _alphaSteps = 24;

  // Half-point size buckets, so the scale swell stays smooth without laying
  // out a painter per glyph per frame.
  static const int _sizeSteps = 2;

  static TextPainter painter(IconData icon, double size, Color color, double alpha) {
    final sizeBucket = (size * _sizeSteps).round().clamp(1, 128);
    final alphaBucket = (alpha * _alphaSteps).round().clamp(0, _alphaSteps);
    final key = Object.hash(icon.codePoint, sizeBucket, alphaBucket, color.toARGB32());
    return _entries.putIfAbsent(key, () {
      final resolved = sizeBucket / _sizeSteps;
      return TextPainter(
        text: TextSpan(
          text: String.fromCharCode(icon.codePoint),
          style: TextStyle(
            fontSize: resolved,
            fontFamily: icon.fontFamily,
            package: icon.fontPackage,
            color: color.withValues(alpha: alphaBucket / _alphaSteps),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
    });
  }
}

/// The logo pattern, as a reusable backdrop.
///
/// All 440 marks are drawn with a single [Canvas.drawAtlas] call against one
/// rasterised sprite, so the cost is one GPU batch rather than 440 paints.
/// That is what makes it affordable on the low-end hardware most of this app's
/// users are on.
///
/// The loop never stops on its own. One batched draw per frame is cheap
/// enough to hold anywhere, and a pattern that freezes after a few minutes
/// reads as a hung screen rather than a considerate one — so nothing throttles
/// it. What does yield on slow hardware is the nav bar's blur, which is the
/// expensive half of this screen; see [DsBackdropPerformance].
///
/// It still degrades where it must, and none of these can crash a screen:
///   * reduce-motion — the pattern is drawn at rest, one batch per repaint;
///   * the sprite still loading — nothing is drawn, and it fades in when ready;
///   * the sprite failing to decode — nothing is drawn, permanently.
class DsGlyphField extends StatefulWidget {
  const DsGlyphField({
    this.sprite = DsGlyphSprite.logo,
    this.color,
    this.opacity = DsGlyphFieldGeometry.patternOpacity,
    this.animate = true,
    this.scrimTo,
    this.motion = DsGlyphFieldMotion.wave,
    super.key,
  });

  final DsGlyphFieldMotion motion;

  // The repeated mark. Defaults to the Baraka logo, which is what the Figma
  // pattern uses.
  final DsGlyphSprite sprite;

  // Defaults to the brand's primary background colour.
  final Color? color;

  final double opacity;

  // When false the field is drawn at rest and no controller is created.
  final bool animate;

  // When set, a radial gradient fades the field towards this colour so
  // content on top stays legible.
  final Color? scrimTo;

  @override
  State<DsGlyphField> createState() => _DsGlyphFieldState();
}

class _DsGlyphFieldState extends State<DsGlyphField> with SingleTickerProviderStateMixin {
  static const Duration _loop = Duration(milliseconds: 4000);

  static Duration _loopFor(DsGlyphFieldMotion motion) => switch (motion) {
    DsGlyphFieldMotion.wave => _loop,
    DsGlyphFieldMotion.orbit => DsGlyphOrbitPainter.loop,
  };

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _loopFor(widget.motion),
  );
  ui.Image? _sprite;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ready = DsGlyphSpriteCache.peek(widget.sprite);
    if (ready != null) {
      _sprite = ready;
      return;
    }
    final image = await DsGlyphSpriteCache.resolve(widget.sprite);
    if (!mounted) return;
    setState(() => _sprite = image);
    _sync();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _sync();
  }

  @override
  void didUpdateWidget(DsGlyphField old) {
    super.didUpdateWidget(old);
    if (old.sprite != widget.sprite) _load();
    if (old.motion != widget.motion) {
      _controller
        ..stop()
        ..duration = _loopFor(widget.motion);
    }
    _sync();
  }

  bool get _still => !widget.animate || _reduceMotion || _sprite == null;

  void _sync() {
    if (!_still) {
      if (!_controller.isAnimating) _controller.repeat();
    } else if (_controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sprite = _sprite;
    final color = widget.color ?? context.ds.brand.brandBackgroundPrimary;

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          painter: switch (widget.motion) {
            DsGlyphFieldMotion.wave => DsGlyphFieldPainter(
              sprite: sprite,
              time: _still ? null : _controller.value,
              color: color,
              opacity: widget.opacity,
              scrimTo: widget.scrimTo,
            ),
            DsGlyphFieldMotion.orbit => DsGlyphOrbitPainter(
              sprite: sprite,
              time: _still ? null : _controller.value,
              color: color,
              opacity: widget.opacity,
            ),
          },
          size: Size.infinite,
        ),
      ),
    );
  }
}

class DsGlyphFieldPainter extends CustomPainter {
  const DsGlyphFieldPainter({
    required this.sprite,
    required this.time,
    required this.color,
    required this.opacity,
    this.scrimTo,
  });

  static const double _scrimRadius = 0.5;
  final ui.Image? sprite;
  final double? time;
  final Color color;
  final double opacity;
  final Color? scrimTo;

  @override
  void paint(Canvas canvas, Size size) {
    final image = sprite;
    if (image != null) {
      final box = size.width * DsGlyphFieldGeometry.boxToViewport;
      final centre = Offset(size.width / 2, size.height / 2);
      final t = time;
      final src = Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());

      final transforms = <RSTransform>[];
      final rects = <Rect>[];
      final colors = <Color>[];

      for (var i = 0; i < DsGlyphFieldGeometry.count; i++) {
        final glyphOpacity = t == null ? DsGlyphFieldGeometry.staticOpacity : glyphOpacityAt(i, t);
        final alpha = glyphOpacity * opacity;
        if (alpha <= 0.004) continue;

        final scale = t == null ? 1.0 : glyphScaleFor(glyphOpacity);
        final extent = DsGlyphFieldGeometry.size(i) * box * scale;
        if (extent < 1) continue;

        transforms.add(
          RSTransform.fromComponents(
            rotation: 0,
            scale: extent / image.width,
            anchorX: image.width / 2,
            anchorY: image.height / 2,
            translateX: centre.dx + DsGlyphFieldGeometry.dx(i) * box,
            translateY: centre.dy + DsGlyphFieldGeometry.dy(i) * box,
          ),
        );
        rects.add(src);
        colors.add(color.withValues(alpha: alpha));
      }

      if (transforms.isNotEmpty) {
        canvas.drawAtlas(
          image,
          transforms,
          rects,
          colors,
          BlendMode.modulate,
          null,
          Paint()..filterQuality = FilterQuality.low,
        );
      }
    }

    final fade = scrimTo;
    if (fade != null) {
      final rect = Offset.zero & size;
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            radius: _scrimRadius,
            colors: [fade.withValues(alpha: 0), fade],
          ).createShader(rect),
      );
    }
  }

  @override
  bool shouldRepaint(DsGlyphFieldPainter old) =>
      old.sprite != sprite ||
      old.time != time ||
      old.color != color ||
      old.opacity != opacity ||
      old.scrimTo != scrimTo;
}

/// Figma home-finance 2198:59276: per glyph a 30s spin, a drift along its own
/// tangent-facing up-axis and a 0.7 dip, which together swirl the field.
class DsGlyphOrbitPainter extends CustomPainter {
  const DsGlyphOrbitPainter({
    required this.sprite,
    required this.time,
    required this.color,
    required this.opacity,
  });

  static const Duration loop = Duration(seconds: 30);

  static const double _box = 874;
  static const double _frameWidth = 402;
  static const double _drift = -142;
  static const double _minScale = 0.7;
  static const Offset _maskCentre = Offset(0, -85);

  static const Curve _driftCurve = Curves.easeInOut;
  static const Curve _spinCurve = Cubic(0.5, 0, 0.5, 1);

  static int get count => kOrbitGlyphs.length ~/ 4;

  final ui.Image? sprite;
  final double? time;
  final Color color;
  final double opacity;

  // 0 at rest, 1 at the 15s keyframe, back to 0 at 30s.
  static double _swing(Curve curve, double t) =>
      t < 0.5 ? curve.transform(t * 2) : 1 - curve.transform(t * 2 - 1);

  static double _maskAt(double distance) {
    final f = distance / kOrbitMaskStep;
    final i = f.floor();
    if (i >= kOrbitMaskCoverage.length - 1) return 0;
    final a = kOrbitMaskCoverage[i];
    return a + (kOrbitMaskCoverage[i + 1] - a) * (f - i);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final image = sprite;
    if (image == null || size.isEmpty) return;

    final k = size.width / _frameWidth;
    final centre = size.center(Offset.zero);
    final t = time ?? 0;
    final drift = _drift * _swing(_driftCurve, t);
    final scale = 1 - (1 - _minScale) * _swing(_spinCurve, t);
    final spin = 360 * _spinCurve.transform(t);
    final src = Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());

    final transforms = <RSTransform>[];
    final rects = <Rect>[];
    final colors = <Color>[];

    for (var i = 0; i < count; i++) {
      final rotation = kOrbitGlyphs[i * 4 + 3];
      final radians = rotation * math.pi / 180;
      final x = kOrbitGlyphs[i * 4] + math.sin(radians) * drift;
      final y = kOrbitGlyphs[i * 4 + 1] + math.cos(radians) * drift;

      final alpha = opacity * (1 - _maskAt((Offset(x, y) - _maskCentre).distance));
      if (alpha <= 0.004) continue;

      transforms.add(
        RSTransform.fromComponents(
          rotation: -(rotation + spin) * math.pi / 180,
          scale: kOrbitGlyphs[i * 4 + 2] * k * scale / image.height,
          anchorX: image.width / 2,
          anchorY: image.height / 2,
          translateX: centre.dx + x * k,
          translateY: centre.dy + y * k,
        ),
      );
      rects.add(src);
      colors.add(color.withValues(alpha: alpha));
    }

    if (transforms.isEmpty) return;
    canvas.save();
    canvas.clipRect(Rect.fromCenter(center: centre, width: _box * k, height: _box * k));
    canvas.drawAtlas(
      image,
      transforms,
      rects,
      colors,
      BlendMode.modulate,
      null,
      Paint()..filterQuality = FilterQuality.low,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(DsGlyphOrbitPainter old) =>
      old.sprite != sprite || old.time != time || old.color != color || old.opacity != opacity;
}
