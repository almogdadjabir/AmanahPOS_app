import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the picture is the button: blurred strip, camera, one label', (t) async {
    final semantics = t.ensureSemantics();
    var taps = 0;
    DsBackdropPerformance.resetForTest();
    DsBackdropPerformance.debugDrawBlur = true;
    addTearDown(() => DsBackdropPerformance.debugDrawBlur = false);
    await t.pumpWidget(
      MaterialApp(
        theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
        home: Scaffold(
          body: Center(
            child: DsPhotoButton(
              semanticLabel: 'Change logo',
              onPressed: () => taps++,
              child: const DsAvatar('Al Noor', size: DsAvatarSize.hero),
            ),
          ),
        ),
      ),
    );

    expect(find.byIcon(PhosphorIconsFill.camera), findsOneWidget);
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(t.getSize(find.byType(DsPhotoButton)), const Size(112, 112));
    expect(find.bySemanticsLabel('Change logo'), findsOneWidget);
    expect(t.getSemantics(find.bySemanticsLabel('Change logo')), isSemantics(isButton: true));

    // The strip is part of the button, not a hole in it.
    await t.tap(find.byIcon(PhosphorIconsFill.camera));
    await t.pump(const Duration(milliseconds: 200));
    expect(taps, 1);
    semantics.dispose();
  });

  testWidgets('a phone that cannot blur keeps the shade and the camera', (t) async {
    DsBackdropPerformance.degradeForTest();
    addTearDown(DsBackdropPerformance.resetForTest);
    await t.pumpWidget(
      MaterialApp(
        theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
        home: Scaffold(
          body: DsPhotoButton(
            semanticLabel: 'Change logo',
            onPressed: () {},
            child: const DsAvatar('Al Noor', size: DsAvatarSize.hero),
          ),
        ),
      ),
    );
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.byIcon(PhosphorIconsFill.camera), findsOneWidget);
  });
}
