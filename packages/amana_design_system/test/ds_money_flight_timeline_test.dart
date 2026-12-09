import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter_test/flutter_test.dart';

DsFlightTimeline ok(double a) => DsFlightTimeline(amount: a, outcome: DsTransferOutcome.success);
DsFlightTimeline fail(double a) => DsFlightTimeline(amount: a, outcome: DsTransferOutcome.failure);

const from = Offset(100, 100);
const to = Offset(100, 500);

void main() {
  test('note count', () {
    expect(ok(500).n, 3);
    expect(ok(1e6).n, 11);
    expect(ok(5e9).n, 18);
  });

  test('tiers', () {
    expect(ok(50000).kinds, everyElement(DsNoteKind.bill));
    expect(ok(2e6).kinds.take(3), [DsNoteKind.bill, DsNoteKind.bill, DsNoteKind.bundle]);
    expect(ok(2e7).kinds.take(3), [DsNoteKind.bundle, DsNoteKind.bundle, DsNoteKind.bill]);
  });

  test('success timings', () {
    final t = ok(1e6);
    expect(t.l0, 380);
    expect(t.d, 680);
    expect(t.lastLand, t.l0 + (t.n - 1) * t.g + t.d);
    expect(t.exitAt, t.lastLand + 120);
    expect(t.stampAt, t.exitAt + 300);
    expect(t.landAt, t.stampAt + 460);
    expect(t.end, t.landAt + 1500);
  });

  test('failure timings', () {
    final t = fail(1e6);
    expect(t.d, 680 + 620 + 680);
    expect(t.exitAt, t.lastLand + 700);
    expect([t.fwd, t.hold, t.ret], [680, 620, 680]);
  });

  test('pending is unsupported', () {
    expect(
      () => DsFlightTimeline(amount: 1e6, outcome: DsTransferOutcome.pending),
      throwsUnimplementedError,
    );
  });

  test('note pose', () {
    final t = ok(1e6);
    expect(dsNotePose(t, 0, t.l0 - 1, from: from, to: to, cs: 1).opacity, 0);
    final p = dsNotePose(t, 0, t.l0 + t.d / 2, from: from, to: to, cs: 1);
    expect(p.offset.dy, inExclusiveRange(from.dy, to.dy));
    expect(p.opacity, 1);
  });

  test('failure note is red while held', () {
    final t = fail(1e6);
    final p = dsNotePose(t, 0, t.l0 + 680 + 300, from: from, to: to, cs: 1);
    expect(p.red, 1);
    expect(p.hue, closeTo(25, 1e-9));
  });

  test('scene balance progress', () {
    final t = ok(1e6);
    expect(dsFlightScene(t, t.lastLand + 1, cardsBig: 1).fromBalanceProgress, closeTo(1, 1e-9));
    expect(dsFlightScene(t, 0, cardsBig: 1).fromBalanceProgress, 0);
    final f = fail(1e6);
    expect(dsFlightScene(f, f.end, cardsBig: 1).fromBalanceProgress, closeTo(0, 1e-9));
  });

  test('scene exit, glow and shake', () {
    final t = ok(1e6);
    expect(dsFlightScene(t, t.exitAt, cardsBig: 1).exit, 0);
    expect(dsFlightScene(t, t.exitAt + 440, cardsBig: 1).exit, 1);
    expect(dsFlightScene(t, t.l0 + t.d + 100, cardsBig: 1).toGlow, greaterThan(0));
    final f = fail(1e6);
    final s = dsFlightScene(f, f.l0 + f.fwd + 10, cardsBig: 1);
    expect(s.toShakeX, isNot(0));
    expect(s.barOpacity, greaterThan(0));
    expect(dsFlightScene(t, t.end, cardsBig: 1).barOpacity, 0);
  });
}
