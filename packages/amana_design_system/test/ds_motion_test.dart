import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/animation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('spring endpoints and samples', () {
    expect(DsMotion.spring.transform(0), 0);
    expect(DsMotion.spring.transform(1), 1);
    expect(DsMotion.spring.transform(0.5), closeTo(0.912, 1e-4));
    expect(DsMotion.spring.transform(0.5125), closeTo((0.912 + 0.9253) / 2, 1e-4));
  });

  test('springBounce keeps overshoot', () {
    expect(DsMotion.springBounce.transform(0.375), closeTo(1.0096, 1e-4));
    expect(DsMotion.springBounce.transform(1), 1);
  });

  test('springOvershoot keeps overshoot', () {
    expect(DsMotion.springOvershoot.transform(0), 0);
    expect(DsMotion.springOvershoot.transform(1), 1);
    expect(DsMotion.springOvershoot.transform(0.5), closeTo(1.0372, 1e-3));
    final peak = [
      for (var i = 0; i <= 200; i++) DsMotion.springOvershoot.transform(i / 200),
    ].reduce((a, b) => a > b ? a : b);
    expect(peak, greaterThan(1.03));
  });

  test('cubic curves and springs', () {
    expect(DsMotion.sheet, const Cubic(.32, .72, 0, 1));
    expect(DsMotion.press, const Cubic(.3, 1.6, .5, 1));
    expect(DsMotion.fade, const Cubic(.25, .1, .25, 1));
    expect(DsMotion.deckSpring.stiffness, 190);
    expect(DsMotion.deckSpringReduced.damping, 40);
  });
}
