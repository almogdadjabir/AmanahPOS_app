import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AnimationController c;
  const from = Rect.fromLTWH(20, 500, 300, 110);

  Future<void> pump(WidgetTester t) async {
    t.view.physicalSize = const Size(400, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    c = AnimationController(
      vsync: const TestVSync(),
      duration: DsMorphOverlay.openDuration,
      reverseDuration: DsMorphOverlay.closeDuration,
    );
    addTearDown(c.dispose);
    await t.pumpWidget(
      MaterialApp(
        theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
        home: DsScaleScope.fixed(
          scale: 1,
          child: DsMorphOverlay(
            animation: c,
            from: from,
            fromRadius: 20,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }

  Color panel(WidgetTester t) => t.widget<ColoredBox>(find.byKey(DsMorphOverlay.panelKey)).color;
  double dim(WidgetTester t) => t.widget<Opacity>(find.byKey(DsMorphOverlay.dimKey)).opacity;

  test('timings match v14', () {
    expect(DsMorphOverlay.openDuration, const Duration(milliseconds: 520));
    expect(DsMorphOverlay.closeDuration, const Duration(milliseconds: 460));
    expect(DsMorphOverlay.dim, .22);
    expect(DsMorphOverlay.openCurve, DsMotion.sheet);
    expect(DsMorphOverlay.closeCurve, const Cubic(.4, 0, .2, 1));
  });

  testWidgets('starts in the field colour and lerps to the base background', (t) async {
    await pump(t);
    final ds = t.element(find.byType(DsMorphOverlay)).ds;
    expect(panel(t), ds.color.globalBackgroundElevated);
    expect(dim(t), 0);
    c.value = 400 / 520;
    await t.pump();
    expect(panel(t), isSameColorAs(ds.color.globalBackgroundBase));
    expect(dim(t), closeTo(1, 1e-6));
  });

  testWidgets('clip grows from the field rect to full screen', (t) async {
    await pump(t);
    final clip = t.widget<ClipPath>(find.byType(ClipPath));
    final start = clip.clipper!.getClip(const Size(400, 800)).getBounds();
    expect(start, from);
    c.value = 1;
    await t.pump();
    final end = t
        .widget<ClipPath>(find.byType(ClipPath))
        .clipper!
        .getClip(const Size(400, 800))
        .getBounds();
    expect(end, const Rect.fromLTWH(0, 0, 400, 800));
  });

  testWidgets('closing fades the background back within 300 ms', (t) async {
    await pump(t);
    c.value = 1;
    await t.pump();
    c.reverse();
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    final ds = t.element(find.byType(DsMorphOverlay)).ds;
    expect(panel(t), isSameColorAs(ds.color.globalBackgroundElevated));
    await t.pumpAndSettle();
  });
}
