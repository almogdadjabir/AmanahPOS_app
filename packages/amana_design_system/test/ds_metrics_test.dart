import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DsMetrics.forWidth', () {
    test('the Figma phone frame is the 1.0 reference', () {
      expect(DsMetrics.forWidth(DsMetrics.baseWidth).scale, 1.0);
    });

    test('a narrower phone scales down proportionally', () {
      // 360 / 402
      expect(DsMetrics.forWidth(360).scale, closeTo(0.8955, 0.001));
    });

    test('a wider phone scales up proportionally', () {
      // 430 / 402
      expect(DsMetrics.forWidth(430).scale, closeTo(1.0697, 0.001));
    });

    test('large screens plateau at maxScale rather than re-basing', () {
      // An earlier version re-based onto a 768 tablet frame here, which made
      // 768.0 render 23% SMALLER than 767.99. Large screens are handled by
      // capping content width, not by rescaling type.
      expect(DsMetrics.forWidth(768).scale, DsMetrics.maxScale);
      expect(DsMetrics.forWidth(1024).scale, DsMetrics.maxScale);
    });

    test('there is no width at which the design snaps', () {
      // Regression guard for the breakpoint discontinuity. The previous version
      // of this test excluded the breakpoint itself, which is precisely why it
      // did not catch 767.99 -> 1.30 followed by 768.0 -> 1.00.
      var previous = DsMetrics.forWidth(200).scale;
      for (var w = 200.0; w <= 2000; w += 0.5) {
        final scale = DsMetrics.forWidth(w).scale;
        expect(
          scale,
          greaterThanOrEqualTo(previous),
          reason: 'design shrank as the screen grew, at width \$w',
        );
        expect((scale - previous).abs(), lessThan(0.01), reason: 'discontinuous jump at width \$w');
        previous = scale;
      }
    });

    test('extremes are clamped so the design cannot distort', () {
      expect(DsMetrics.forWidth(200).scale, DsMetrics.minScale);
      expect(DsMetrics.forWidth(4000).scale, DsMetrics.maxScale);
    });
  });

  test('dp and sp scale, and zero stays zero', () {
    final m = DsMetrics.forWidth(DsMetrics.baseWidth * 1.4); // clamps to maxScale
    expect(m.scale, DsMetrics.maxScale);
    expect(m.dp(16), closeTo(20.8, 0.001));
    expect(m.sp(22), closeTo(28.6, 0.001));
    expect(m.dp(0), 0);
  });

  test('scaled() memoises so a rebuild does not reallocate the type set', () {
    const m = DsMetrics(scale: 1.2);
    expect(identical(DsTextStyles.regular.scaled(m), DsTextStyles.regular.scaled(m)), isTrue);
  });

  test('scaled() leaves a type set untouched at scale 1', () {
    const m = DsMetrics(scale: 1);
    expect(identical(DsTextStyles.regular.scaled(m), DsTextStyles.regular), isTrue);
  });

  test('scaled() scales font size and tracking but not the height multiplier', () {
    const m = DsMetrics(scale: 2);
    final scaled = DsTextStyles.regular.scaled(m);
    expect(scaled.largeTitle.fontSize, DsTextStyles.regular.largeTitle.fontSize! * 2);
    expect(scaled.largeTitle.height, DsTextStyles.regular.largeTitle.height);
    expect(scaled.largeTitle.letterSpacing, DsTextStyles.regular.largeTitle.letterSpacing! * 2);
  });

  testWidgets('DsScaleScope publishes metrics derived from the viewport', (tester) async {
    tester.view.physicalSize = const Size(804, 1748); // 402 x 874 at dpr 2
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    late DsMetrics seen;
    await tester.pumpWidget(
      MaterialApp(
        home: DsScaleScope(
          child: Builder(
            builder: (context) {
              seen = DsMetrics.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    expect(seen.scale, 1.0);
  });

  testWidgets('DsScaleScope ignores the OS font setting — type comes from the '
      'Figma variables', (tester) async {
    late TextScaler seen;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(402, 874), textScaler: TextScaler.linear(2.4)),
        child: MaterialApp(
          home: DsScaleScope(
            child: Builder(
              builder: (context) {
                seen = MediaQuery.textScalerOf(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      ),
    );

    // The in-app Larger Text control (DsTypeScale.large) is the sanctioned
    // way to enlarge type; the OS setting must not compound with it.
    expect(seen.scale(10), 10);
  });

  testWidgets('a widget with no scope still measures off the device width', (tester) async {
    late DsMetrics seen;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(DsMetrics.baseWidth, 874)),
        child: Builder(
          builder: (context) {
            seen = DsMetrics.of(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(seen.scale, 1.0);
  });
}
