import 'package:flutter/widgets.dart';
import 'ds_plain_icon.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../generated/ds_primitives.g.dart';
import '../generated/ds_semantic.g.dart';
import '../theme/ds_context.dart';
import 'ds_glyph_field.dart';
import 'ds_status_field_data.dart';

enum _Phase { loading, pending, success, failure }

// Full-bleed transaction status: a phyllotaxis glyph field with a wave
// rippling outward from the centre, behind a status badge.
// Swapping [DsStatusView.loading] for [DsStatusView.success] or
// [DsStatusView.failure] animates the badge up, cross-fades the glyphs and
// brings the caller-supplied content in underneath.
// The package carries no copy, so every string is the caller's.
class DsStatusView extends StatefulWidget {
  const DsStatusView._({
    required _Phase phase,
    required this.semanticLabel,
    this.content,
    this.action,
    super.key,
  }) : _phase = phase;

  const DsStatusView.loading({required String semanticLabel, Key? key})
    : this._(phase: _Phase.loading, semanticLabel: semanticLabel, key: key);

  const DsStatusView.pending({
    required String semanticLabel,
    required Widget content,
    Widget? action,
    Key? key,
  }) : this._(
         phase: _Phase.pending,
         semanticLabel: semanticLabel,
         content: content,
         action: action,
         key: key,
       );

  const DsStatusView.success({
    required String semanticLabel,
    required Widget content,
    Widget? action,
    Key? key,
  }) : this._(
         phase: _Phase.success,
         semanticLabel: semanticLabel,
         content: content,
         action: action,
         key: key,
       );

  const DsStatusView.failure({
    required String semanticLabel,
    Widget? content,
    Widget? action,
    Key? key,
  }) : this._(
         phase: _Phase.failure,
         semanticLabel: semanticLabel,
         content: content,
         action: action,
         key: key,
       );

  final String semanticLabel;
  final Widget? content;
  final Widget? action;
  final _Phase _phase;

  @override
  State<DsStatusView> createState() => _DsStatusViewState();
}

class _DsStatusViewState extends State<DsStatusView> with TickerProviderStateMixin {
  static const Duration _loopDuration = Duration(milliseconds: kLoopMs);
  static const Duration _revealDuration = Duration(milliseconds: 600);

  // Badge is 135 on a 402 frame, and sits dead centre while loading but at
  // 24% of the height once settled. The field follows it.
  static const double _badgeToWidth = 135 / 402;
  static const double _badgeMin = 96;
  static const double _badgeMax = 168;
  static const double _loadingCentre = 0.5;
  static const double _settledCentre = 209.5 / 874;

  static const double _riseDistance = 16;
  static const double _fallbackHeight = 874;

  late final AnimationController _field = AnimationController(vsync: this, duration: _loopDuration);

  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: _revealDuration,
    value: widget._phase == _Phase.loading ? 0 : 1,
  );

  bool _reduceMotion = false;

  _Phase _settled = _Phase.success;

  @override
  void initState() {
    super.initState();
    if (widget._phase != _Phase.loading) _settled = widget._phase;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      if (_field.isAnimating) _field.stop();
      _reveal.value = widget._phase == _Phase.loading ? 0 : 1;
    } else if (!_field.isAnimating) {
      _field.repeat();
    }
  }

  @override
  void didUpdateWidget(DsStatusView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget._phase != _Phase.loading) _settled = widget._phase;
    if (oldWidget._phase == widget._phase) return;
    final settling = widget._phase != _Phase.loading;
    if (_reduceMotion) {
      _reveal.value = settling ? 1 : 0;
    } else if (settling) {
      _reveal.forward();
    } else {
      _reveal.reverse();
    }
  }

  @override
  void dispose() {
    _field.dispose();
    _reveal.dispose();
    super.dispose();
  }

  static double _window(double t, double begin, double end, Curve curve) =>
      curve.transform(((t - begin) / (end - begin)).clamp(0.0, 1.0));

  IconData get _settledBadge => switch (_settled) {
    _Phase.failure => PhosphorIconsFill.xCircle,
    _Phase.pending => _loadingBadge,
    _ => PhosphorIconsFill.sealCheck,
  };

  IconData get _settledGlyph => switch (_settled) {
    _Phase.failure => PhosphorIconsFill.xCircle,
    _Phase.pending => _loadingBadge,
    _ => PhosphorIconsFill.arrowCircleUp,
  };

  Color _settledColor(DsColors c) => switch (_settled) {
    _Phase.failure => c.systemNegativeForegroundPrimary,
    _Phase.pending => c.systemWarningForegroundPrimary,
    _ => c.systemPositiveForegroundPrimary,
  };

  static const IconData _loadingBadge = PhosphorIconsFill.clock;

  @override
  Widget build(BuildContext context) {
    final c = context.ds.color;

    return Semantics(
      container: true,
      explicitChildNodes: true,
      liveRegion: true,
      header: true,
      headingLevel: 1,
      label: widget.semanticLabel,
      child: ColoredBox(
        color: c.globalBackgroundBase,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.hasBoundedHeight ? constraints.maxHeight : _fallbackHeight;
            final badgeSize = (width * _badgeToWidth).clamp(_badgeMin, _badgeMax);
            final fieldBox = width * DsGlyphFieldGeometry.boxToViewport;

            return AnimatedBuilder(
              animation: Listenable.merge([_field, _reveal]),
              builder: (context, _) {
                final reveal = _reveal.value;
                final swap = _window(reveal, 0, 0.667, Curves.easeInOut);
                final travel = _window(reveal, 0, 0.867, Curves.easeOutCubic);
                final contentIn = _window(reveal, 0.333, 0.867, Curves.easeOutCubic);
                final actionIn = _window(reveal, 0.433, 0.967, Curves.easeOutCubic);
                final centre =
                    (_loadingCentre + (_settledCentre - _loadingCentre) * travel) * height;

                return SizedBox(
                  width: width,
                  height: height,
                  child: Stack(
                    fit: StackFit.expand,
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: (width - fieldBox) / 2,
                        top: centre - fieldBox / 2,
                        width: fieldBox,
                        height: fieldBox,
                        child: CustomPaint(
                          painter: _StatusFieldPainter(
                            time: _reduceMotion ? null : _field.value,
                            swap: swap,
                            loadingGlyph: _loadingBadge,
                            settledGlyph: _settledGlyph,
                            loadingColor: c.systemWarningForegroundPrimary,
                            settledColor: _settledColor(c),
                            scrimClear: c.overlayScrimClear,
                            scrim: c.overlayScrim,
                          ),
                        ),
                      ),
                      Positioned(
                        left: (width - badgeSize) / 2,
                        top: centre - badgeSize / 2,
                        width: badgeSize,
                        height: badgeSize,
                        child: _badge(c, swap, badgeSize),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxHeight: height),
                          child: SingleChildScrollView(
                            reverse: true,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (widget.content != null) _rise(contentIn, widget.content!),
                                if (widget.action != null)
                                  _rise(
                                    actionIn,
                                    Padding(
                                      padding: EdgeInsets.all(context.ds.space.md),
                                      child: widget.action!,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _badge(DsColors c, double swap, double size) => Stack(
    fit: StackFit.passthrough,
    children: [
      if (swap < 1)
        Opacity(
          opacity: 1 - swap,
          child: _glyph(PhosphorIconsFill.clock, c.systemWarningForegroundPrimary, size),
        ),
      if (swap > 0) Opacity(opacity: swap, child: _glyph(_settledBadge, _settledColor(c), size)),
    ],
  );

  Widget _glyph(IconData icon, Color color, double size) {
    final k = size / 135;
    return ShaderMask(
      blendMode: BlendMode.srcATop,
      shaderCallback: (bounds) => RadialGradient(
        colors: [
          const Color(0xFFFFFFFF).withValues(alpha: DsOpacity.o30),
          const Color(0xFFFFFFFF).withValues(alpha: DsOpacity.o0),
        ],
      ).createShader(bounds),
      child: DsPlainIcon(
        icon,
        size: size,
        color: color,
        shadows: [
          Shadow(
            color: const Color(0xFF909090).withValues(alpha: DsOpacity.o20),
            offset: Offset(3.75 * k, 3.75 * k),
            blurRadius: 7.5 * k,
          ),
        ],
      ),
    );
  }

  Widget _rise(double t, Widget child) => Opacity(
    opacity: t.clamp(0.0, 1.0),
    child: Transform.translate(offset: Offset(0, (1 - t) * _riseDistance), child: child),
  );
}

class _StatusFieldPainter extends CustomPainter {
  const _StatusFieldPainter({
    required this.time,
    required this.swap,
    required this.loadingGlyph,
    required this.settledGlyph,
    required this.loadingColor,
    required this.settledColor,
    required this.scrimClear,
    required this.scrim,
  });

  final double? time;
  final double swap;
  final IconData loadingGlyph;
  final IconData settledGlyph;
  final Color loadingColor;
  final Color settledColor;
  final Color scrimClear;
  final Color scrim;

  static const double _scrimRadius = 0.5;

  @override
  void paint(Canvas canvas, Size size) {
    final box = size.width;
    final centre = Offset(size.width / 2, size.height / 2);

    if (swap < 1) _pass(canvas, box, centre, loadingGlyph, loadingColor, 1 - swap);
    if (swap > 0) _pass(canvas, box, centre, settledGlyph, settledColor, swap);

    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          radius: _scrimRadius,
          colors: [scrimClear, scrim],
        ).createShader(rect),
    );
  }

  void _pass(Canvas canvas, double box, Offset centre, IconData icon, Color color, double fade) {
    final t = time;
    for (var i = 0; i < DsGlyphFieldGeometry.count; i++) {
      final opacity = t == null ? DsGlyphFieldGeometry.staticOpacity : glyphOpacityAt(i, t);
      final alpha = opacity * DsGlyphFieldGeometry.patternOpacity * fade;
      if (alpha <= 0.004) continue;

      final scale = t == null ? 1.0 : glyphScaleFor(opacity);
      final extent = DsGlyphFieldGeometry.size(i) * box * scale;
      if (extent < 1) continue;

      final painter = DsGlyphCache.painter(icon, extent, color, alpha);
      painter.paint(
        canvas,
        Offset(
          centre.dx + DsGlyphFieldGeometry.dx(i) * box - painter.width / 2,
          centre.dy + DsGlyphFieldGeometry.dy(i) * box - painter.height / 2,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(_StatusFieldPainter old) =>
      old.time != time ||
      old.swap != swap ||
      old.loadingGlyph != loadingGlyph ||
      old.settledGlyph != settledGlyph ||
      old.loadingColor != loadingColor ||
      old.settledColor != settledColor ||
      old.scrim != scrim ||
      old.scrimClear != scrimClear;
}
