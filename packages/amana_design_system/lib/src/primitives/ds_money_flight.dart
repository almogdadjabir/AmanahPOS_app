import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../generated/ds_font.g.dart';
import '../generated/ds_palette.g.dart';
import '../theme/ds_context.dart';
import 'ds_money_flight_timeline.dart';

class DsMoneyFlightController extends ChangeNotifier {
  DsFlightTimeline? _timeline;
  double _atMs = 0;
  double _cardsBig = 1;
  Ticker? _ticker;
  Completer<void>? _done;
  bool _reduce = false;
  int _pulse = 0;
  DsFlightScene? _scene;
  double _sceneAt = double.nan;

  DsFlightTimeline? get timeline => _timeline;

  @visibleForTesting
  String? debugCreditText;
  @visibleForTesting
  int debugCreditLayouts = 0;
  double get atMs => _atMs;

  DsFlightScene? get scene {
    final t = _timeline;
    if (t == null) return null;
    if (_scene == null || _sceneAt != _atMs) {
      _scene = dsFlightScene(t, _atMs, cardsBig: _cardsBig);
      _sceneAt = _atMs;
    }
    return _scene;
  }

  Future<void> play(
    DsFlightTimeline t, {
    required TickerProvider vsync,
    double cardsBig = 1,
    bool? reduceMotion,
  }) {
    _disposeTicker();
    _complete();
    _timeline = t;
    _atMs = 0;
    _cardsBig = cardsBig;
    _scene = null;
    _pulse = 0;
    final host = vsync is State ? vsync as State : null;
    _reduce =
        reduceMotion ??
        (host != null &&
            host.mounted &&
            (MediaQuery.maybeDisableAnimationsOf(host.context) ?? false));
    final done = _done = Completer<void>();
    _ticker = vsync.createTicker(_tick)..start();
    notifyListeners();
    return done.future;
  }

  void seek(DsFlightTimeline t, double atMs, {double cardsBig = 1}) {
    stop();
    _timeline = t;
    _atMs = atMs;
    _cardsBig = cardsBig;
    _scene = null;
    notifyListeners();
  }

  void stop() {
    _disposeTicker();
    _complete();
  }

  void _tick(Duration elapsed) {
    final t = _timeline!;
    _atMs = _reduce ? t.end : elapsed.inMicroseconds / 1000;
    _haptics(t);
    if (_atMs >= t.end) {
      _complete();
      if (_reduce) _disposeTicker();
    }
    notifyListeners();
  }

  void _haptics(DsFlightTimeline t) {
    final pulses = t.isFail ? const [0.0, 80.0, 160.0] : const [0.0, 60.0];
    while (_pulse < pulses.length && _atMs >= t.stampAt + pulses[_pulse]) {
      final medium = !t.isFail && _pulse == 1;
      unawaited(medium ? HapticFeedback.mediumImpact() : HapticFeedback.heavyImpact());
      _pulse = _reduce ? pulses.length : _pulse + 1;
    }
  }

  void _complete() {
    final d = _done;
    if (d != null && !d.isCompleted) d.complete();
  }

  void _disposeTicker() {
    _ticker?.dispose();
    _ticker = null;
  }

  @override
  void dispose() {
    _disposeTicker();
    _complete();
    super.dispose();
  }
}

class DsMoneyFlight extends StatelessWidget {
  const DsMoneyFlight({
    required this.controller,
    required this.fromRect,
    required this.toRect,
    required this.debitText,
    required this.declinedText,
    this.creditText = '',
    this.creditTextBuilder,
    super.key,
  });

  final DsMoneyFlightController controller;
  final Rect fromRect, toRect;
  final String debitText, creditText, declinedText;
  final String Function(double progress)? creditTextBuilder;

  @override
  Widget build(BuildContext context) {
    final style = context.ds.text.subheadline
        .withWeight(700)
        .copyWith(
          color: const Color(0xFFFFFFFF),
          fontFeatures: const [FontFeature.tabularFigures()],
        );
    return IgnorePointer(
      child: _FlightPaint(
        controller: controller,
        fromRect: fromRect,
        toRect: toRect,
        debitText: debitText,
        creditText: creditText,
        creditTextBuilder: creditTextBuilder,
        declinedText: declinedText,
        style: style,
      ),
    );
  }
}

class _FlightPaint extends StatefulWidget {
  const _FlightPaint({
    required this.controller,
    required this.fromRect,
    required this.toRect,
    required this.debitText,
    required this.creditText,
    required this.creditTextBuilder,
    required this.declinedText,
    required this.style,
  });

  final DsMoneyFlightController controller;
  final Rect fromRect, toRect;
  final String debitText, creditText, declinedText;
  final String Function(double progress)? creditTextBuilder;
  final TextStyle style;

  @override
  State<_FlightPaint> createState() => _FlightPaintState();
}

class _FlightPaintState extends State<_FlightPaint> {
  final TextPainter _debit = TextPainter(textDirection: TextDirection.ltr, maxLines: 1);
  final _CreditLabel _credit = _CreditLabel();
  final TextPainter _declined = TextPainter(textDirection: TextDirection.ltr, maxLines: 1);

  @override
  void initState() {
    super.initState();
    _layout(null);
  }

  @override
  void didUpdateWidget(_FlightPaint old) {
    super.didUpdateWidget(old);
    _layout(old);
  }

  void _layout(_FlightPaint? old) {
    final w = widget, restyle = old == null || old.style != w.style;
    void set(TextPainter p, String text, String? was) {
      if (!restyle && text == was) return;
      p
        ..text = TextSpan(text: text, style: w.style)
        ..layout();
    }

    set(_debit, w.debitText, old?.debitText);
    _credit
      ..controller = w.controller
      ..builder = w.creditTextBuilder
      ..fallback = w.creditText
      ..style = w.style;
    set(_declined, w.declinedText, old?.declinedText);
  }

  @override
  void dispose() {
    _debit.dispose();
    _credit.dispose();
    _declined.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.infinite,
    painter: _FlightPainter(
      controller: widget.controller,
      from: widget.fromRect,
      to: widget.toRect,
      debit: _debit,
      credit: _credit,
      declined: _declined,
      textKey: Object.hash(
        widget.debitText,
        widget.creditText,
        widget.creditTextBuilder,
        widget.declinedText,
        widget.style,
      ),
    ),
  );
}

class _CreditLabel {
  final TextPainter _painter = TextPainter(textDirection: TextDirection.ltr, maxLines: 1);
  DsMoneyFlightController? controller;
  String Function(double progress)? builder;
  String fallback = '';
  TextStyle? style;
  String? _text;
  TextStyle? _style;

  TextPainter resolve(double progress) {
    final text = builder?.call(progress) ?? fallback;
    if (text != _text || style != _style) {
      _text = text;
      _style = style;
      _painter
        ..text = TextSpan(text: text, style: style)
        ..layout();
      controller?.debugCreditLayouts++;
    }
    controller?.debugCreditText = text;
    return _painter;
  }

  void dispose() => _painter.dispose();
}

class _FlightPainter extends CustomPainter {
  _FlightPainter({
    required this.controller,
    required this.from,
    required this.to,
    required this.debit,
    required this.credit,
    required this.declined,
    required this.textKey,
  }) : super(repaint: controller);

  final DsMoneyFlightController controller;
  final Rect from, to;
  final TextPainter debit, declined;
  final _CreditLabel credit;
  final int textKey;

  static const Color _white = Color(0xFFFFFFFF);
  static final Color _band = dsOklch(0.95, 0.035, 85);

  @override
  void paint(Canvas canvas, Size size) {
    final t = controller.timeline, s = controller.scene;
    if (t == null || s == null || controller.atMs >= t.end) return;
    final at = controller.atMs, cs = (size.width - 32) / 264;
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    for (var i = 0; i < t.n; i++) {
      final p = dsNotePose(t, i, at, from: from.center, to: to.center, cs: cs);
      if (p.opacity > 0) _note(canvas, p);
    }
    _pill(
      canvas,
      debit,
      Offset(from.center.dx, from.top + s.debitOffsetY),
      s.debitScale,
      s.debitOpacity,
      DsPalette.gray950,
      shadow: false,
    );
    _pill(
      canvas,
      t.isFail ? declined : credit.resolve(math.max(1 / t.n, s.creditProgress)),
      Offset(to.center.dx, to.bottom + 16 + s.creditOffsetY),
      s.creditScale,
      s.creditOpacity,
      t.isFail ? DsPalette.red500 : DsPalette.amana600,
      shadow: true,
    );
    if (s.barOpacity > 0) {
      final c = Offset(
        (from.center.dx + to.center.dx) / 2,
        from.center.dy + 0.53 * (to.center.dy - from.center.dy),
      );
      _bar(canvas, c, (180 * cs / 1.3).roundToDouble(), s);
    }
    canvas.restore();
  }

  void _note(Canvas canvas, DsNotePose p) {
    final hue = p.hue.roundToDouble();
    final bg = dsOklch(p.lightness, p.chroma, hue);
    canvas
      ..save()
      ..translate(p.offset.dx, p.offset.dy)
      ..rotate(p.rotationDeg * math.pi / 180)
      ..scale(p.scaleX, p.scaleY);
    if (p.opacity < 1) {
      canvas.saveLayer(
        const Rect.fromLTRB(-48, -40, 48, 48),
        Paint()..color = Color.fromRGBO(0, 0, 0, p.opacity),
      );
    }
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = _white.withValues(alpha: .5);
    if (p.kind == DsNoteKind.bill) {
      final r = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-23, -13, 46, 26),
        const Radius.circular(4),
      );
      _shadow(canvas, r.shift(const Offset(0, 6)), .16, 14);
      canvas
        ..drawRRect(r, Paint()..color = bg)
        ..drawRRect(r.deflate(1), ring)
        ..drawCircle(Offset.zero, 6, Paint()..color = _white.withValues(alpha: .6));
      final dot = Paint()..color = _white.withValues(alpha: .5);
      canvas
        ..drawCircle(const Offset(-14.5, -4.5), 2.5, dot)
        ..drawCircle(const Offset(14.5, 4.5), 2.5, dot);
    } else {
      final bg2 = Paint()..color = dsOklch(0.6, 0.11, hue);
      final r = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-28, -17, 52, 30),
        const Radius.circular(4),
      );
      final mid = r.shift(const Offset(2, 2.5));
      canvas
        ..drawRRect(r.shift(const Offset(4, 5)), bg2)
        ..drawRRect(mid, bg2)
        ..drawRRect(
          mid.deflate(.5),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = _white.withValues(alpha: .3),
        );
      _shadow(canvas, r.shift(const Offset(0, 8)), .2, 16);
      const band = Rect.fromLTWH(-7, -18, 11, 32);
      canvas
        ..drawRRect(r, Paint()..color = bg)
        ..drawRRect(r.deflate(1), ring)
        ..drawRect(
          band.inflate(.5),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = const Color(0x0F000000),
        )
        ..drawRect(band, Paint()..color = _band);
    }
    if (p.opacity < 1) canvas.restore();
    canvas.restore();
  }

  static void _shadow(
    Canvas canvas,
    RRect r,
    double alpha,
    double blur, [
    Color base = const Color(0xFF000000),
  ]) {
    canvas.drawRRect(
      r,
      Paint()
        ..color = base.withValues(alpha: alpha)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur / 2),
    );
  }

  void _pill(
    Canvas canvas,
    TextPainter text,
    Offset c,
    double scale,
    double opacity,
    Color bg, {
    required bool shadow,
  }) {
    if (opacity <= 0) return;
    const h = 30.0;
    final w = text.width + 24;
    final r = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: w, height: h),
      const Radius.circular(h / 2),
    );
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..scale(scale);
    if (opacity < 1) {
      canvas.saveLayer(r.outerRect.inflate(48), Paint()..color = Color.fromRGBO(0, 0, 0, opacity));
    }
    if (shadow) _shadow(canvas, r.shift(const Offset(0, 6)), .18, 16);
    canvas.drawRRect(r, Paint()..color = bg);
    text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
    if (opacity < 1) canvas.restore();
    canvas.restore();
  }

  void _bar(Canvas canvas, Offset c, double width, DsFlightScene s) {
    const glow = Color(0xFFE5484D);
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..saveLayer(
        Rect.fromCenter(center: Offset.zero, width: width + 64, height: 96),
        Paint()..color = Color.fromRGBO(0, 0, 0, s.barOpacity.clamp(0, 1)),
      );
    final bar = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: width * s.barScale, height: 6),
      const Radius.circular(3),
    );
    _shadow(canvas, bar, .6, 16, glow);
    canvas
      ..drawRRect(bar, Paint()..color = DsPalette.red500)
      ..scale(s.barIconScale);
    final icon = RRect.fromRectAndRadius(
      Rect.fromCircle(center: Offset.zero, radius: 18),
      const Radius.circular(18),
    );
    _shadow(canvas, icon.shift(const Offset(0, 6)), .4, 16, glow);
    final x = Paint()
      ..color = _white
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawRRect(icon, Paint()..color = DsPalette.red500)
      ..drawLine(const Offset(-5, -5), const Offset(5, 5), x)
      ..drawLine(const Offset(5, -5), const Offset(-5, 5), x)
      ..restore()
      ..restore();
  }

  @override
  bool shouldRepaint(_FlightPainter old) =>
      old.controller != controller || old.from != from || old.to != to || old.textKey != textKey;
}

@visibleForTesting
Color dsOklch(double l, double c, double hueDeg) {
  final h = hueDeg * math.pi / 180, a = c * math.cos(h), b = c * math.sin(h);
  final l1 = math.pow(l + 0.3963377774 * a + 0.2158037573 * b, 3);
  final m1 = math.pow(l - 0.1055613458 * a - 0.0638541728 * b, 3);
  final s1 = math.pow(l - 0.0894841775 * a - 1.2914855480 * b, 3);
  int ch(num x) {
    final v = x <= 0.0031308 ? 12.92 * x : 1.055 * math.pow(x, 1 / 2.4) - 0.055;
    return (v.clamp(0, 1) * 255).round();
  }

  return Color.fromARGB(
    255,
    ch(4.0767416621 * l1 - 3.3077115913 * m1 + 0.2309699292 * s1),
    ch(-1.2684380046 * l1 + 2.6097574011 * m1 - 0.3413193965 * s1),
    ch(-0.0041960863 * l1 - 0.7034186147 * m1 + 1.7076147010 * s1),
  );
}
