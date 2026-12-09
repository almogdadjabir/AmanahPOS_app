import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget wrap(Widget child, {bool reduceMotion = false}) => MaterialApp(
  theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: DsScaleScope.fixed(
      scale: 1,
      child: Scaffold(body: Center(child: child)),
    ),
  ),
);

void main() {
  testWidgets('a bone outside a scope still sweeps', (tester) async {
    await tester.pumpWidget(wrap(const DsSkeleton(width: 120, height: 20)));

    expect(find.byType(DsSkeletonScope), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('bones in one scope share a single sweep', (tester) async {
    await tester.pumpWidget(
      wrap(
        const DsSkeletonScope(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DsSkeleton(width: 120, height: 20),
              DsSkeleton.line(width: 60),
              DsSkeletonText(child: Text('0 UZS')),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(DsSkeletonScope), findsOneWidget);
  });

  testWidgets('reduced motion leaves the placeholders still', (tester) async {
    await tester.pumpWidget(
      wrap(
        const DsSkeletonScope(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DsSkeleton(width: 120, height: 20),
              DsSkeletonText(child: Text('0 UZS')),
            ],
          ),
        ),
        reduceMotion: true,
      ),
    );
    await tester.pump();

    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('placeholders are hidden from screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(wrap(const DsSkeletonText(child: Text('0 UZS'))));

    expect(find.bySemanticsLabel('0 UZS'), findsNothing);
    handle.dispose();
  });
}
