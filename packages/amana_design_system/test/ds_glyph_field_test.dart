import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host(Widget child, {bool reduceMotion = false}) => MaterialApp(
  theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
  home: MediaQuery(
    data: MediaQueryData(size: const Size(402, 874), disableAnimations: reduceMotion),
    child: Scaffold(body: SizedBox(width: 402, height: 400, child: child)),
  ),
);

/// Null while the field is at rest; the painter's clock otherwise.
double? _time(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(of: find.byType(DsGlyphField), matching: find.byType(CustomPaint)),
  );
  return (paint.painter! as DsGlyphFieldPainter).time;
}

double? _orbitTime(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(of: find.byType(DsGlyphField), matching: find.byType(CustomPaint)),
  );
  return (paint.painter! as DsGlyphOrbitPainter).time;
}

void main() {
  setUp(DsBackdropPerformance.resetForTest);
  tearDown(DsBackdropPerformance.resetForTest);

  test('the shared geometry is the exported 440-glyph Figma pattern', () {
    // DsStatusView and DsGlyphField must measure the same asset, or the
    // backdrop and the status wave would drift apart.
    expect(DsGlyphFieldGeometry.count, 440);
    expect(DsGlyphFieldGeometry.figmaFrameWidth, 402);
    expect(DsGlyphFieldGeometry.boxToViewport, 644 / 402);
  });

  testWidgets('renders without throwing while the sprite is still loading', (tester) async {
    // The first frame has no texture yet — it must draw nothing, not crash.
    await tester.pumpWidget(host(const DsGlyphField()));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(host(const SizedBox.shrink()));
  });

  testWidgets('an undecodable sprite degrades to no backdrop, not a crash', (tester) async {
    await tester.pumpWidget(
      host(
        const DsGlyphField(
          sprite: DsGlyphSprite.asset('assets/icons/does_not_exist.svg'),
          animate: false,
        ),
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(DsGlyphField), findsOneWidget);
  });

  testWidgets('reduce-motion draws at rest rather than blank', (tester) async {
    await tester.pumpWidget(host(const DsGlyphField(), reduceMotion: true));
    // Settling proves nothing is looping.
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('animate: false never starts a controller', (tester) async {
    await tester.pumpWidget(host(const DsGlyphField(animate: false)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps animating on a device the backdrop governor has degraded', (tester) async {
    // The pattern is one batched draw per frame and must never freeze: a
    // frozen backdrop reads as a hung screen. Only the blur yields.
    DsBackdropPerformance.degradeForTest();

    await tester.pumpWidget(host(const DsGlyphField()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final first = _time(tester);
    await tester.pump(const Duration(milliseconds: 500));
    final second = _time(tester);

    expect(first, isNotNull, reason: 'the field should be running, not at rest');
    expect(second, isNot(first));
    await tester.pumpWidget(host(const SizedBox.shrink()));
  });

  testWidgets('reduce motion still holds it at rest', (tester) async {
    await tester.pumpWidget(host(const DsGlyphField(), reduceMotion: true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(_time(tester), isNull);
  });

  testWidgets('an icon sprite still works, for non-logo fields', (tester) async {
    await tester.pumpWidget(
      host(
        const DsGlyphField(sprite: DsGlyphSprite.icon(PhosphorIconsFill.sealCheck), animate: false),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a scrim colour does not break painting', (tester) async {
    await tester.pumpWidget(host(const DsGlyphField(animate: false, scrimTo: Color(0xFFFFFFFF))));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test('sprite identity is by source, so the cache does not thrash', () {
    expect(
      DsGlyphSprite.logo,
      const DsGlyphSprite.asset('assets/icons/amana_mark.svg', package: 'amana_design_system'),
    );
    expect(
      const DsGlyphSprite.icon(PhosphorIconsFill.sealCheck),
      const DsGlyphSprite.icon(PhosphorIconsFill.sealCheck),
    );
    expect(DsGlyphSprite.logo, isNot(const DsGlyphSprite.icon(PhosphorIconsFill.sealCheck)));
  });

  test('the backdrop guard degrades only after sustained over-budget frames', () {
    expect(DsBackdropPerformance.degraded, isFalse);
    expect(DsBackdropPerformance.budget.inMicroseconds, lessThanOrEqualTo(16666));
  });

  test('the orbit pattern is the 439-glyph home-finance export on a 30s loop', () {
    expect(DsGlyphOrbitPainter.count, 439);
    expect(DsGlyphOrbitPainter.loop, const Duration(seconds: 30));
  });

  testWidgets('wave stays the default, so the status pattern is untouched', (tester) async {
    await tester.pumpWidget(host(const DsGlyphField(animate: false)));
    final paint = tester.widget<CustomPaint>(
      find.descendant(of: find.byType(DsGlyphField), matching: find.byType(CustomPaint)),
    );
    expect(paint.painter, isA<DsGlyphFieldPainter>());
  });

  testWidgets('orbit runs on its own 30s clock', (tester) async {
    await tester.pumpWidget(host(const DsGlyphField(motion: DsGlyphFieldMotion.orbit)));
    await tester.runAsync(() => DsGlyphSpriteCache.resolve(DsGlyphSprite.logo));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    final first = _orbitTime(tester);
    await tester.pump(const Duration(seconds: 3));
    final second = _orbitTime(tester);

    expect(first, isNotNull);
    expect(second! - first!, closeTo(0.1, 0.01));
    await tester.pumpWidget(host(const SizedBox.shrink()));
  });

  testWidgets('orbit holds at rest under reduce motion', (tester) async {
    await tester.pumpWidget(
      host(const DsGlyphField(motion: DsGlyphFieldMotion.orbit), reduceMotion: true),
    );
    await tester.pump();
    await tester.pumpAndSettle();
    expect(_orbitTime(tester), isNull);
    expect(tester.takeException(), isNull);
  });
}
