import 'dart:math' as math;
import 'dart:ui';

enum DsTransferOutcome { success, failure, pending }

enum DsNoteKind { bill, bundle }

double _cl(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);
double _eio(double u) => u < .5 ? 4 * u * u * u : 1 - math.pow(-2 * u + 2, 3) / 2;
double _eo(double u) => 1 - math.pow(1 - u, 3).toDouble();
double _back(double u) {
  const c1 = 1.70158, c3 = c1 + 1;
  return 1 + c3 * math.pow(u - 1, 3) + c1 * math.pow(u - 1, 2);
}

double _rnd(int i, int j) {
  final v = math.sin(i * 12.9898 + j * 78.233) * 43758.5453;
  return v - v.floorToDouble();
}

double _bump(double d, double w) => d >= 0 && d <= w ? math.sin(math.pi * d / w) : 0;

class DsFlightTimeline {
  const DsFlightTimeline._({
    required this.outcome,
    required this.n,
    required this.kinds,
    required this.l0,
    required this.d,
    required this.g,
    required this.lastLand,
    required this.exitAt,
    required this.stampAt,
    required this.landAt,
    required this.end,
    required this.fwd,
    required this.hold,
    required this.ret,
  });

  factory DsFlightTimeline({required double amount, required DsTransferOutcome outcome}) {
    if (outcome == DsTransferOutcome.pending) {
      throw UnimplementedError('pending flight is not rendered');
    }
    final fail = outcome == DsTransferOutcome.failure;
    final n = math
        .max(3, math.min(18, 2 + 3 * (math.log(math.max(1000, amount) / 1000) / math.ln10)))
        .round();
    final tier = amount < 100000
        ? 0
        : amount < 1000000
        ? 1
        : amount < 10000000
        ? 2
        : 3;
    final kinds = List<DsNoteKind>.generate(
      n,
      (i) => tier <= 1
          ? DsNoteKind.bill
          : tier == 2
          ? (i % 3 == 2 ? DsNoteKind.bundle : DsNoteKind.bill)
          : (i % 3 == 2 ? DsNoteKind.bill : DsNoteKind.bundle),
    );
    const l0 = 380.0, fwd = 680.0, hold = 620.0, ret = 680.0;
    final double d, g;
    if (fail) {
      d = fwd + hold + ret;
      g = n > 1 ? math.min(80, (3000 - l0 - d) / (n - 1)) : 0;
    } else {
      d = 680;
      g = n > 1 ? math.min(90, (1760 - l0 - d) / (n - 1)) : 0;
    }
    final lastLand = l0 + (n - 1) * g + d;
    final exitAt = lastLand + (fail ? 700 : 120);
    final stampAt = exitAt + 300;
    final landAt = stampAt + 460;
    return DsFlightTimeline._(
      outcome: outcome,
      n: n,
      kinds: kinds,
      l0: l0,
      d: d,
      g: g,
      lastLand: lastLand,
      exitAt: exitAt,
      stampAt: stampAt,
      landAt: landAt,
      end: landAt + 1500,
      fwd: fwd,
      hold: hold,
      ret: ret,
    );
  }

  final DsTransferOutcome outcome;
  final int n;
  final List<DsNoteKind> kinds;
  final double l0, d, g, lastLand, exitAt, stampAt, landAt, end;
  final double fwd, hold, ret;

  bool get isFail => outcome == DsTransferOutcome.failure;
}

class DsNotePose {
  const DsNotePose({
    required this.kind,
    required this.offset,
    required this.rotationDeg,
    required this.scaleX,
    required this.scaleY,
    required this.opacity,
    required this.hue,
    required this.red,
    required this.lightness,
    required this.chroma,
  });

  final DsNoteKind kind;
  final Offset offset;
  final double rotationDeg, scaleX, scaleY, opacity, hue, red;
  final double lightness, chroma;
}

DsNotePose dsNotePose(
  DsFlightTimeline t,
  int i,
  double atMs, {
  required Offset from,
  required Offset to,
  required double cs,
}) {
  final fail = t.isFail;
  final D = t.d;
  final t0 = t.l0 + i * t.g, rel = atMs - t0, lt = rel / D;
  final side = i % 2 != 0 ? 1 : -1, ty = t.kinds[i], heavy = ty == DsNoteKind.bundle;
  final p0 = Offset(from.dx + (_rnd(i, 1) - .5) * 140 * cs, from.dy + (_rnd(i, 2) - .5) * 50 * cs);
  final p2 = Offset(
    to.dx + (_rnd(i, 3) - .5) * (fail ? 40 : 90) * cs,
    to.dy + (_rnd(i, 4) - .5) * 36 * cs,
  );
  final bow = (heavy ? 30 + _rnd(i, 5) * 30 : 70 + _rnd(i, 5) * 70) * (fail ? 0.3 : 1);
  final p1 = Offset((p0.dx + p2.dx) / 2 + side * bow, (p0.dy + p2.dy) / 2 - 10);
  final live = rel > 0 && rel < D;
  double u, s, op, jx = 0, red = 0;
  if (fail) {
    final f = t.fwd, hd = t.hold, rt = t.ret;
    if (rel < f) {
      u = 0.46 * _eo(_cl(rel / f));
    } else if (rel < f + hd) {
      u = 0.46 + 0.01 * math.sin((rel - f) / 30);
      jx = 3 * math.sin((rel - f) / 18);
    } else {
      u = 0.46 * (1 - _eio(_cl((rel - f - hd) / rt)));
    }
    red = _cl((rel - f + 40) / 120) * (1 - _cl((rel - f - hd) / rt));
    s = rel < 120
        ? .5 + .5 * _eo(_cl(rel / 120))
        : rel > D - 200
        ? 1 - .5 * _cl((rel - D + 200) / 200)
        : 1;
    op = !live
        ? 0
        : rel < 100
        ? rel / 100
        : rel > D - 150
        ? (D - rel) / 150
        : 1;
  } else {
    u = _eio(_cl(lt));
    s = lt < .25 ? .5 + .5 * _eo(_cl(lt) / .25) : (lt > .8 ? 1 - .45 * ((_cl(lt) - .8) / .2) : 1);
    op = !live
        ? 0
        : lt < .12
        ? lt / .12
        : lt > .85
        ? (1 - lt) / .15
        : 1;
  }
  final a = (1 - u) * (1 - u), b = 2 * (1 - u) * u, c = u * u;
  final fp = fail ? u / 0.46 * 0.6 : u;
  final r0 = (_rnd(i, 6) - .5) * 40;
  final r1 = r0 + side * (heavy ? 30 + _rnd(i, 7) * 40 : 140 + _rnd(i, 7) * 160);
  final ll = _cl(lt);
  final fl = heavy
      ? .85 + .15 * math.cos(ll * math.pi * 2).abs()
      : .55 + .45 * math.cos(ll * math.pi * (2 + _rnd(i, 8) * 2)).abs();
  final hue0 = 128 + _rnd(i, 10) * 24, hue = hue0 - (hue0 - 25) * red;
  final nx = a * p0.dx + b * p1.dx + c * p2.dx + jx;
  final ny = a * p0.dy + b * p1.dy + c * p2.dy;
  return DsNotePose(
    kind: ty,
    offset: Offset(nx, ny),
    rotationDeg: r0 + (r1 - r0) * fp,
    scaleX: s,
    scaleY: s * fl,
    opacity: op,
    hue: hue,
    red: red,
    lightness: 0.74 + _rnd(i, 9) * .08 - 0.06 * red,
    chroma: 0.12 + 0.05 * red,
  );
}

class DsFlightScene {
  const DsFlightScene({
    required this.fromBalanceProgress,
    required this.debitOpacity,
    required this.debitOffsetY,
    required this.debitScale,
    required this.returned,
    required this.creditOpacity,
    required this.creditScale,
    required this.creditProgress,
    required this.creditOffsetY,
    required this.toGlow,
    required this.toShakeX,
    required this.fromPulse,
    required this.toPulse,
    required this.barOpacity,
    required this.barScale,
    required this.barIconScale,
    required this.exit,
  });

  final double fromBalanceProgress;
  final double debitOpacity, debitOffsetY, debitScale;
  final bool returned;
  final double creditOpacity, creditScale, creditProgress, creditOffsetY;
  final double toGlow, toShakeX;
  final double fromPulse, toPulse;
  final double barOpacity, barScale, barIconScale;
  final double exit;

  double get cardScaleFrom => fromPulse;
  double get cardScaleTo => toPulse;
}

DsFlightScene dsFlightScene(DsFlightTimeline t, double atMs, {required double cardsBig}) {
  final fail = t.isFail, ok = !fail, at = atMs, cs = cardsBig;
  final D = t.d;
  double recoil = 0, land = 0, out = 0, ret = 0;
  for (var i = 0; i < t.n; i++) {
    final t0 = t.l0 + i * t.g, rel = at - t0;
    recoil = math.max(recoil, _bump(rel, 160));
    land = math.max(land, _bump(rel - D, 220));
    out += _cl(rel / 300) / t.n;
    if (fail) ret += _cl((rel - D + 300) / 300) / t.n;
  }
  final firstLand = t.l0 + D, tH = t.l0 + t.fwd;
  final fromBalanceProgress = fail ? out - ret : _eio(_cl((at - t.l0) / (t.lastLand - t.l0)));
  final prog = _eio(_cl((at - firstLand) / math.max(1, t.lastLand - firstLand)));
  final press = at < 260 ? math.sin(math.pi * at / 260) : 0;
  final dIn = _eo(_cl((at - 120) / 300));
  final dOut = fail ? _cl((at - t.exitAt + 80) / 200) : _cl((at - t.lastLand + 100) / 400);
  final ex = _cl((at - t.exitAt) / 440), ee = ex * ex;
  double toGlow, toX = 0;
  if (ok) {
    toGlow = math.min(_cl((at - firstLand + 80) / 160), 1 - _cl((at - t.lastLand - 60) / 300));
  } else {
    toGlow = _cl((at - tH + 40) / 120) * (1 - _cl((at - t.exitAt) / 200)) * 0.9;
    final d = at - tH;
    toX = d > 0 ? 7 * math.sin(d / 22) * math.exp(-d / 180) : 0;
  }
  final cOut = _cl((at - t.exitAt + 80) / 200);
  final cu = ok ? _cl((at - firstLand + 60) / 380) : _cl((at - tH + 40) / 380);
  final bA = _cl((at - tH + 60) / 200);
  final barOp = fail
      ? _cl((at - tH + 60) / 120) *
            (1 - _cl((at - t.lastLand + 300) / 250)) *
            (0.88 + 0.12 * math.sin(at / 30))
      : 0.0;
  return DsFlightScene(
    fromBalanceProgress: fromBalanceProgress,
    debitOpacity: dIn * (1 - dOut),
    debitOffsetY: -46 + (1 - dIn) * 10 - dOut * 12,
    debitScale: 0.9 + 0.1 * dIn,
    returned: fail && at > t.lastLand - 220,
    creditOpacity: _cl(cu * 3) * (1 - cOut),
    creditScale: 0.6 + 0.4 * _back(cu),
    creditProgress: ok ? math.max(1 / t.n, prog) : 0,
    creditOffsetY: cOut * 10,
    toGlow: toGlow,
    toShakeX: toX / cs,
    fromPulse: 1 - 0.035 * press - 0.012 * recoil + (fail ? 0.03 * land : 0),
    toPulse: 1 + (ok ? 0.03 * land : 0),
    barOpacity: barOp,
    barScale: _eo(bA),
    barIconScale: 0.6 + 0.4 * _back(bA),
    exit: ee,
  );
}
