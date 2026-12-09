// Guards the Figma field in ds_status_field_data.dart: the baked geometry and
// the wave law derived from it. The wave is the thing worth protecting — every
// glyph runs one identical track, delayed strictly by its radius, and that is
// the only reason the front reads as a ring rather than a twinkle.
import 'dart:math' as math;

import 'package:amana_design_system/src/primitives/ds_status_field_data.dart';
import 'package:flutter_test/flutter_test.dart';

const int _glyphs = 440;
const double _box = 644;

/// Loop position at which glyph [i] is at its brightest.
double _peakOf(int i) => kGlyphDelay[i] + (kRiseMs / kLoopMs);

void main() {
  test('the export carries the whole field', () {
    expect(kGlyphGeometry.length, _glyphs * 3);
    expect(glyphCount, _glyphs);
    expect(kGlyphDelay.length, _glyphs, reason: 'every glyph animates, not a subset');
  });

  test('geometry is the Figma phyllotaxis spiral', () {
    // r = 14.11 * sqrt(n) over 440 glyphs in a 644 box.
    for (final n in const [1, 50, 200, 439]) {
      expect(glyphRadius(n) / math.sqrt(n), closeTo(14.11, 0.2), reason: 'radius law at n=$n');
    }
    var maxR = 0.0;
    for (var i = 0; i < _glyphs; i++) {
      maxR = math.max(maxR, glyphRadius(i));
    }
    expect(maxR, closeTo(kMaxRadius, 0.2));
    expect(maxR, lessThan(_box / 2), reason: 'field must fit its box');

    // Sizes follow the sine envelope: smallest at the centre and rim.
    final sizes = [for (var i = 0; i < _glyphs; i++) kGlyphGeometry[i * 3 + 2] / 10];
    expect(sizes.reduce(math.min), closeTo(5.35, 0.1));
    expect(sizes.reduce(math.max), closeTo(20.61, 0.1));
  });

  test('timings are the ones Figma keyframes', () {
    expect(kLoopMs, 3500);
    expect(kSweepMs, 2200);
    expect(kRiseMs, 400);
    expect(kFallMs, 400);
    expect(kBaseOpacity, 0.05);
    expect(kPeakOpacity, 1.0);
    expect(kBaseScale, 0.85);
    expect(kPeakScale, 1.10);
    expect(kPatternOpacity, 0.70);

    // The front clears the rim at 2.6s, leaving 0.9s of rest before repeating.
    expect(kSweepMs + kRiseMs, 2600);
    expect(kSweepMs + kRiseMs + kFallMs, lessThan(kLoopMs));
  });

  test('delay is strictly proportional to radius', () {
    for (var i = 0; i < _glyphs; i++) {
      final expected = glyphRadius(i) / kMaxRadius * kSweepMs / kLoopMs;
      expect(kGlyphDelay[i], closeTo(expected, 1e-12));
    }
    expect(kGlyphDelay[0], closeTo(0, 1e-9), reason: 'the centre glyph leads');
    expect(kGlyphDelay.reduce(math.max), closeTo(kSweepMs / kLoopMs, 1e-3));
  });

  test('the lit glyphs form a ring that sweeps outward', () {
    // This is the property the whole design rests on: at any instant the
    // glyphs above the baseline occupy one contiguous band of radius, and that
    // band marches from the centre to the rim.
    var previousInner = -1.0;

    for (final t in const [0.10, 0.25, 0.40, 0.55, 0.70]) {
      final lit = [
        for (var i = 0; i < _glyphs; i++)
          if (glyphOpacityAt(i, t) > 0.3) glyphRadius(i),
      ]..sort();

      expect(lit, isNotEmpty, reason: 'something should be lit at t=$t');

      final inner = lit.first;
      final outer = lit.last;

      // Contiguous: no unlit glyph sits inside the band.
      for (var i = 0; i < _glyphs; i++) {
        final r = glyphRadius(i);
        if (r > inner && r < outer) {
          expect(glyphOpacityAt(i, t), greaterThan(0.3), reason: 'hole in the ring at r=$r, t=$t');
        }
      }

      expect(inner, greaterThan(previousInner), reason: 'the ring must travel outward');
      previousInner = inner;
    }

    expect(previousInner, greaterThan(200), reason: 'and reach the rim');
  });

  test('every glyph runs the same pulse, only offset', () {
    for (var i = 0; i < _glyphs; i++) {
      final peak = _peakOf(i);
      expect(glyphOpacityAt(i, peak), closeTo(kPeakOpacity, 1e-5), reason: 'glyph $i peaks');
      expect(
        glyphOpacityAt(i, peak - kRiseMs / kLoopMs),
        closeTo(kBaseOpacity, 1e-5),
        reason: 'glyph $i starts flat',
      );
      expect(
        glyphOpacityAt(i, peak + kFallMs / kLoopMs),
        closeTo(kBaseOpacity, 1e-5),
        reason: 'glyph $i ends flat',
      );
    }
  });

  test('the loop is seamless and never leaves its range', () {
    for (var step = 0; step <= 200; step++) {
      final t = step / 200;
      for (var i = 0; i < _glyphs; i++) {
        final o = glyphOpacityAt(i, t);
        expect(o, inInclusiveRange(kBaseOpacity, kPeakOpacity), reason: 'glyph $i at t=$t');
      }
    }
    // Nothing is mid-pulse as the loop wraps, so 1.0 meets 0.0 cleanly.
    for (var i = 0; i < _glyphs; i++) {
      expect(glyphOpacityAt(i, 0), kBaseOpacity);
      expect(glyphOpacityAt(i, 1), kBaseOpacity);
    }
  });

  test('scale tracks opacity across the whole pulse', () {
    expect(glyphScaleFor(kBaseOpacity), closeTo(kBaseScale, 1e-9));
    expect(glyphScaleFor(kPeakOpacity), closeTo(kPeakScale, 1e-9));
    expect(
      glyphScaleFor((kBaseOpacity + kPeakOpacity) / 2),
      closeTo((kBaseScale + kPeakScale) / 2, 1e-9),
    );
  });
}
