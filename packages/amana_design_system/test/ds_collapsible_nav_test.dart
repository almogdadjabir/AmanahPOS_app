import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget harness({
  bool enabled = true,
  Object? resetKey,
  Widget? body,
  double contentHeight = 3000,
  ScrollPhysics? physics,
}) => MaterialApp(
  home: DsCollapsibleNav(
    enabled: enabled,
    resetKey: resetKey,
    child: Scaffold(
      body:
          body ??
          ListView(
            physics: physics,
            children: [SizedBox(height: contentHeight)],
          ),
    ),
  ),
);

DsCollapsibleNavController scopeOf(WidgetTester tester) =>
    DsCollapsibleNav.maybeOf(tester.element(find.byType(Scaffold)))!;

Future<void> scroll(WidgetTester tester, double dy, {Finder? on}) async {
  await tester.drag(on ?? find.byType(ListView).first, Offset(0, dy));
  await tester.pump();
}

void main() {
  testWidgets('scrolling down collapses, scrolling up expands', (tester) async {
    await tester.pumpWidget(harness());
    expect(scopeOf(tester).value, isFalse);

    await scroll(tester, -300);
    expect(scopeOf(tester).value, isTrue);

    await scroll(tester, 100);
    expect(scopeOf(tester).value, isFalse);
  });

  testWidgets('stays expanded near the top', (tester) async {
    await tester.pumpWidget(harness());
    await scroll(tester, -40);
    expect(scopeOf(tester).value, isFalse);
  });

  testWidgets('stays expanded on a page too short to scroll far', (tester) async {
    await tester.pumpWidget(harness(contentHeight: 700));
    await scroll(tester, -100);
    expect(scopeOf(tester).value, isFalse);
  });

  testWidgets('ignores horizontal scrollables', (tester) async {
    await tester.pumpWidget(
      harness(
        body: ListView(scrollDirection: Axis.horizontal, children: const [SizedBox(width: 3000)]),
      ),
    );
    await tester.drag(find.byType(ListView), const Offset(-300, 0));
    await tester.pump();
    expect(scopeOf(tester).value, isFalse);
  });

  testWidgets('ignores a small inner list', (tester) async {
    await tester.pumpWidget(
      harness(
        body: Column(
          children: [
            SizedBox(height: 200, child: ListView(children: const [SizedBox(height: 3000)])),
          ],
        ),
      ),
    );
    await scroll(tester, -300);
    expect(scopeOf(tester).value, isFalse);
  });

  testWidgets('notifies once per change, not per scroll tick', (tester) async {
    await tester.pumpWidget(harness());
    var notifications = 0;
    scopeOf(tester).addListener(() => notifications++);

    await scroll(tester, -200);
    await scroll(tester, -200);
    await scroll(tester, -200);

    expect(notifications, 1);
  });

  testWidgets('a new resetKey expands', (tester) async {
    await tester.pumpWidget(harness(resetKey: 0));
    await scroll(tester, -300);
    expect(scopeOf(tester).value, isTrue);

    await tester.pumpWidget(harness(resetKey: 1));
    expect(scopeOf(tester).value, isFalse);
  });

  testWidgets('disabled expands and stays expanded', (tester) async {
    await tester.pumpWidget(harness());
    await scroll(tester, -300);
    expect(scopeOf(tester).value, isTrue);

    await tester.pumpWidget(harness(enabled: false));
    expect(scopeOf(tester).value, isFalse);

    await scroll(tester, -300);
    expect(scopeOf(tester).value, isFalse);
  });

  testWidgets('a screen reader keeps the bar expanded', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      accessibleNavigation: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await tester.pumpWidget(harness());
    await scroll(tester, -300);
    expect(scopeOf(tester).value, isFalse);
  });

  testWidgets('the overscroll bounce at the end does not expand', (tester) async {
    await tester.pumpWidget(harness(physics: const BouncingScrollPhysics()));
    await scroll(tester, -2300);
    expect(scopeOf(tester).value, isTrue);

    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(scopeOf(tester).value, isTrue);
  });

  testWidgets('maybeOf is null without a scope', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    expect(DsCollapsibleNav.maybeOf(tester.element(find.byType(Scaffold))), isNull);
  });
}
