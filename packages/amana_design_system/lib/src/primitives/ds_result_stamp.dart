import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'ds_money_flight.dart';
import 'ds_money_flight_timeline.dart';

double _cl(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);
double _eo(double u) => 1 - math.pow(1 - u, 3).toDouble();
double _back(double u) {
  const c1 = 2.2, c3 = c1 + 1;
  return 1 + c3 * math.pow(u - 1, 3) + c1 * math.pow(u - 1, 2);
}

double _bump(double d, double w) => d >= 0 && d <= w ? math.sin(math.pi * d / w) : 0;
double _hann(double d, double w) =>
    d >= 0 && d <= w ? 0.5 - 0.5 * math.cos(2 * math.pi * d / w) : 0;
double _kf(double t, List<(double, double)> pts) {
  if (t <= pts.first.$1) return pts.first.$2;
  for (var i = 1; i < pts.length; i++) {
    if (t <= pts[i].$1) {
      final (t0, v0) = pts[i - 1];
      final (t1, v1) = pts[i];
      final u = (t - t0) / (t1 - t0), e = u * u * (3 - 2 * u);
      return v0 + (v1 - v0) * e;
    }
  }
  return pts.last.$2;
}

double _sealOpacity(DsFlightTimeline t, double at) {
  if (at < t.stampAt - 30) return 0;
  return _cl(_cl((at - t.stampAt) / (t.landAt - t.stampAt)) * 3);
}

class DsResultStamp extends StatelessWidget {
  const DsResultStamp({required this.controller, required this.radius, super.key});

  final DsMoneyFlightController controller;
  final double radius;

  static double radiusFor({required Size area}) =>
      math.max(56, math.min(area.width * 0.46, area.height / 2 - 4));

  @visibleForTesting
  static double debugSealOpacity(DsMoneyFlightController c) {
    final t = c.timeline;
    return t == null ? 0 : _sealOpacity(t, c.atMs);
  }

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(radius * 2), painter: _StampPainter(controller, radius));
}

class _Palette {
  const _Palette(this.dot, this.ring, this.flash, this.out, this.fill0, this.fill1, this.sh);

  final Color dot, ring, flash, out, fill0, fill1, sh;
}

const _ok = _Palette(
  Color(0xFF5FBF82),
  Color(0xFF7FCF99),
  Color(0xFF86EFAC),
  Color(0xFFA3F0C0),
  Color(0xFF4FD884),
  Color(0xFF22B35A),
  Color(0xFF16783C),
);
const _fail = _Palette(
  Color(0xFFE88079),
  Color(0xFFF0A29C),
  Color(0xFFF8968C),
  Color(0xFFFBC4BF),
  Color(0xFFF37A72),
  Color(0xFFF43F5E),
  Color(0xFFA0281E),
);

const _okKf = [(0.0, 1.0), (70.0, .84), (210.0, 1.08), (330.0, .97), (450.0, 1.0)];
const _failKf = [(0.0, 1.0), (60.0, .88), (190.0, 1.04), (320.0, 1.0)];

class _StampPainter extends CustomPainter {
  _StampPainter(this.controller, this.radius) : super(repaint: controller);

  final DsMoneyFlightController controller;
  final double radius;

  static const _white = Color(0xFFFFFFFF);
  static final RRect _outer = RRect.fromRectAndRadius(
    const Rect.fromLTWH(-45, -45, 90, 90),
    const Radius.circular(24),
  );
  static final RRect _inner = RRect.fromRectAndRadius(
    const Rect.fromLTWH(-42, -42, 84, 84),
    const Radius.circular(20),
  );
  static final Path _outerPath = _rosette(_outer);
  static final Path _innerPath = _rosette(_inner);

  static Path _rosette(RRect r) {
    final p = Path()..addRRect(r);
    return Path()
      ..addPath(p, Offset.zero)
      ..addPath(p, Offset.zero, matrix4: Matrix4.rotationZ(math.pi / 4).storage);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = controller.timeline;
    if (t == null) return;
    final at = controller.atMs;
    if (at <= t.stampAt) return;
    final ok = !t.isFail, fail = t.isFail, pal = ok ? _ok : _fail;
    final r = radius, k = r / 180;
    final lt = at - t.landAt, u = _cl((at - t.stampAt) / (t.landAt - t.stampAt));
    final from = ok ? 2.7 : 2.3;
    double sx, sy, rot = 0, blur = 0, shY = 6, shB = 12, shA = 0.3;
    if (lt < 0) {
      final e = u * u, s = from - (from - 1) * e;
      sx = sy = s;
      rot = ok ? -24 * (1 - u) : 0;
      blur = 6 * (1 - u);
      shY = 6 + 26 * (1 - e);
      shB = 12 + 30 * (1 - e);
      shA = 0.1 + 0.2 * e;
    } else if (ok) {
      final s = _kf(lt, _okKf);
      sx = s + (1 - s) * 0.55;
      sy = s;
    } else {
      final s = _kf(lt, _failKf);
      sx = s + (1 - s) * 0.4;
      sy = s;
      rot = 10 * math.sin(lt / 38) * math.exp(-lt / 200);
    }
    final sh = lt >= 0 && lt < 260 ? 1 - lt / 260 : 0.0;
    final idle = lt - 1300, ph = idle > 0 && !fail ? idle % 2200 : -1.0;
    final front2 = ph < 0 ? -1e9 : (ph / 1000) * r * 1.1;
    final beat = ph < 0 ? 0.0 : _hann(ph, 900);
    sx *= 1 + 0.05 * beat;
    sy *= 1 + 0.05 * beat;
    final front = lt < 0 ? -1e9 : (lt / (ok ? 720 : 900)) * r * 1.05 + 36 * k;
    final rip = ok ? 0.38 : 0.25, spin = ok ? 0.00005 : 0.00002;
    final shake = Offset(
      ok ? math.cos(lt / 21) * 1.5 * sh : math.sin(lt / 14) * 5 * sh,
      ok ? math.sin(lt / 16) * 3 * sh : 0,
    );

    canvas
      ..save()
      ..translate(size.width / 2 + shake.dx, size.height / 2 + shake.dy);

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    void ring(double d, double op) {
      if (op <= 0) return;
      canvas.drawCircle(Offset.zero, d / 2 - 1, ringPaint..color = pal.ring.withValues(alpha: op));
    }

    for (var j = 0; j < (ok ? 3 : 1); j++) {
      final t0 = lt - j * 150, p = _cl(t0 / 950);
      ring(60 + (2 * r * 1.15 - 60) * _eo(p), t0 < 0 ? 0 : (1 - p) * 0.5);
    }
    if (ph >= 0) {
      final p = _cl(ph / 1800);
      ring(
        70 + (2 * r * 1.1 - 70) * (0.5 - 0.5 * math.cos(math.pi * p)),
        0.3 * math.sin(math.pi * p) * (1 - p * 0.4),
      );
    }

    _dots(canvas, pal, lt, r, k, front, front2, rip, spin, fail);

    final fp = _cl(lt / 420), flashOp = lt < 0 ? 0.0 : (1 - fp) * 0.9;
    if (flashOp > 0) {
      final d = 120 + 220 * _eo(fp);
      canvas.drawCircle(
        Offset.zero,
        d / 2,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset.zero,
            d / 2 * math.sqrt2,
            [pal.flash.withValues(alpha: .6 * flashOp), pal.flash.withValues(alpha: 0)],
            const [0, .7],
          ),
      );
    }

    final sealOp = _sealOpacity(t, at);
    if (sealOp > 0) {
      _seal(canvas, pal, ok, sealOp, rot, sx, sy, blur, shY, shB, shA);
    }
    canvas.restore();
  }

  void _dots(
    Canvas canvas,
    _Palette pal,
    double lt,
    double r,
    double k,
    double front,
    double front2,
    double rip,
    double spin,
    bool fail,
  ) {
    const n = 170;
    final c = r / math.sqrt(n);
    final ia = math.max(0.0, lt - 900), ap = _cl(ia / 1200), amp = ap * ap * (3 - 2 * ap);
    final dot = Paint();
    final glyph = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (var i = 1; i <= n; i++) {
      final rr0 = c * math.sqrt(i), th = i * 2.39996323 + ia * spin, rr = rr0 / r;
      final wob = math.sin(ia / 650 + i * 0.91), wob2 = math.sin(ia / 900 + i * 1.37);
      final prof = math.exp(-math.pow((rr - 0.62) / 0.3, 2));
      final edge = 1 - 0.85 * _cl((rr - 0.86) / 0.16);
      final baseOp = (0.1 + 0.5 * prof) * edge * (fail ? 0.8 : 1);
      final sz = math.max(4.0, (5 + 13 * math.exp(-math.pow((rr - 0.6) / 0.38, 2))) * k);
      final du = _cl((front - rr0) / (54 * k));
      if (du <= 0) continue;
      final w2 = _hann(front2 - rr0 + 60 * k, 220 * k);
      final ds = _back(du) * (1 + rip * _bump(front - rr0, 100 * k) + 0.18 * w2 + 0.06 * amp * wob);
      final rad = rr0 - (1 - _eo(du)) * 16 * k + 4 * k * w2;
      final op = math.min(1.0, baseOp * _cl(du * 2) * (1 + 0.45 * w2 + 0.18 * amp * wob2));
      if (op <= 0 || ds <= 0) continue;
      final o = Offset(math.cos(th) * rad, math.sin(th) * rad - 2.5 * k * amp * wob2);
      canvas.drawCircle(o, sz / 2 * ds, dot..color = pal.dot.withValues(alpha: op));
      if (sz < 11) continue;
      final fs = sz * (fail ? 0.5 : 0.62) * ds;
      glyph
        ..strokeWidth = fs * 0.14
        ..color = _white.withValues(alpha: op);
      if (fail) {
        final a = fs * 0.25;
        canvas
          ..drawLine(o + Offset(-a, -a), o + Offset(a, a), glyph)
          ..drawLine(o + Offset(a, -a), o + Offset(-a, a), glyph);
      } else {
        final a = fs * 0.34, w = fs * 0.26;
        canvas
          ..drawLine(o + Offset(0, a), o + Offset(0, -a), glyph)
          ..drawPath(
            Path()
              ..moveTo(o.dx - w, o.dy - a + w)
              ..lineTo(o.dx, o.dy - a)
              ..lineTo(o.dx + w, o.dy - a + w),
            glyph,
          );
      }
    }
  }

  void _seal(
    Canvas canvas,
    _Palette pal,
    bool ok,
    double op,
    double rot,
    double sx,
    double sy,
    double blur,
    double shY,
    double shB,
    double shA,
  ) {
    canvas
      ..save()
      ..rotate(rot * math.pi / 180)
      ..scale(sx, sy);
    final layer = Paint()..color = Color.fromRGBO(0, 0, 0, op);
    if (blur > 0) layer.imageFilter = ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur);
    canvas
      ..saveLayer(Rect.fromCircle(center: Offset.zero, radius: 160), layer)
      ..drawPath(
        _outerPath.shift(Offset(0, shY)),
        Paint()
          ..color = pal.sh.withValues(alpha: shA)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, shB / 2),
      )
      ..drawPath(_outerPath, Paint()..color = pal.out)
      ..drawPath(
        _innerPath,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset.zero,
            42 * math.sqrt2,
            [pal.fill0, pal.fill1],
            const [0, .75],
          ),
      )
      ..drawCircle(
        Offset.zero,
        35,
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(-15.3, -42.2),
            const Offset(15.3, 42.2),
            [_white.withValues(alpha: .3), _white.withValues(alpha: 0)],
            const [0, .6],
          ),
      );
    if (ok) {
      const ink = Color(0xFFF4FFF7), shadow = Color(0x4000501E);
      _bar(canvas, const Offset(-12, 6), math.pi / 4, 27, 10, ink, shadow);
      _bar(canvas, const Offset(6.5, -0.5), -math.pi / 4, 45, 10, ink, shadow);
    } else {
      const ink = Color(0xFFFFFAF0), shadow = Color(0x40502800);
      _bar(canvas, const Offset(0, -6), 0, 10, 30, ink, shadow);
      _bar(canvas, const Offset(0, 18), 0, 10, 10, ink, shadow);
    }
    canvas
      ..restore()
      ..restore();
  }

  static void _bar(
    Canvas canvas,
    Offset c,
    double angle,
    double w,
    double h,
    Color ink,
    Color shadow,
  ) {
    final r = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: w, height: h),
      Radius.circular(math.min(w, h) / 2),
    );
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(angle)
      ..drawRRect(r.shift(const Offset(0, 1)), Paint()..color = shadow)
      ..drawRRect(r, Paint()..color = ink)
      ..restore();
  }

  @override
  bool shouldRepaint(_StampPainter old) => old.controller != controller || old.radius != radius;
}
