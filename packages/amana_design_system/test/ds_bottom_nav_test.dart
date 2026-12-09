import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// One theme per mode and scale, so a re-pump never starts AnimatedTheme.
final _themes = <(DsThemeMode, DsTypeScale), ThemeData>{};

Widget wrap(
  Widget child, {
  DsThemeMode mode = DsThemeMode.light,
  DsTypeScale scale = DsTypeScale.regular,
  double width = 402,
}) => MaterialApp(
  theme: _themes.putIfAbsent((mode, scale), () => dsThemeData(mode: mode, scale: scale)),
  home: DsScaleScope.fixed(
    scale: 1,
    child: Scaffold(
      body: Center(
        child: SizedBox(width: width, child: child),
      ),
    ),
  ),
);

const _items = [
  DsBottomNavItem(icon: PhosphorIconsFill.house, label: 'Main'),
  DsBottomNavItem(icon: PhosphorIconsRegular.user, label: 'Profile'),
  DsBottomNavItem(icon: PhosphorIconsRegular.ticket, label: 'Events', badge: 'NEW'),
  DsBottomNavItem(icon: PhosphorIconsRegular.roadHorizon, label: 'Trips', badge: 'NEW'),
];

void main() {
  testWidgets('reports the tapped index', (tester) async {
    final taps = <int>[];
    await tester.pumpWidget(
      wrap(DsBottomNav(items: _items, selectedIndex: 0, onChanged: taps.add)),
    );

    await tester.tap(find.text('Events'));
    await tester.pump();

    expect(taps, [2]);
  });

  testWidgets('renders a badge only for items that carry one', (tester) async {
    await tester.pumpWidget(wrap(DsBottomNav(items: _items, selectedIndex: 0, onChanged: (_) {})));

    expect(find.text('NEW'), findsNWidgets(2));
  });

  testWidgets('omits the action when it is null', (tester) async {
    await tester.pumpWidget(wrap(DsBottomNav(items: _items, selectedIndex: 0, onChanged: (_) {})));

    expect(find.text('AI'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders the action and reports its press', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      wrap(
        DsBottomNav(
          items: _items,
          selectedIndex: 0,
          onChanged: (_) {},
          action: DsBottomNavAction(
            icon: const Icon(PhosphorIconsRegular.sparkle),
            label: 'AI',
            onPressed: () => pressed++,
          ),
        ),
      ),
    );

    await tester.tap(find.text('AI'));
    await tester.pump();

    expect(pressed, 1);
  });

  testWidgets('an icon-only action keeps its label for screen readers only', (tester) async {
    await tester.pumpWidget(
      wrap(
        DsBottomNav(
          items: _items,
          selectedIndex: 0,
          onChanged: (_) {},
          action: DsBottomNavAction(
            icon: const Icon(PhosphorIconsRegular.magnifyingGlass),
            label: 'Search',
            showLabel: false,
            onPressed: () {},
          ),
        ),
      ),
    );

    expect(find.text('Search'), findsNothing);
    expect(find.bySemanticsLabel('Search'), findsOneWidget);
  });

  testWidgets('does not overflow at the large type scale', (tester) async {
    await tester.pumpWidget(
      wrap(
        DsBottomNav(
          items: _items,
          selectedIndex: 0,
          onChanged: (_) {},
          action: const DsBottomNavAction(
            icon: Icon(PhosphorIconsRegular.sparkle),
            label: 'AI',
            onPressed: _noop,
          ),
        ),
        scale: DsTypeScale.large,
        width: 320,
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('does not overflow with long localized labels', (tester) async {
    const long = [
      DsBottomNavItem(icon: PhosphorIconsFill.house, label: 'Asosiy sahifa'),
      DsBottomNavItem(icon: PhosphorIconsRegular.user, label: 'Shaxsiy kabinet'),
      DsBottomNavItem(icon: PhosphorIconsRegular.ticket, label: 'Tadbirlar', badge: 'YANGI'),
      DsBottomNavItem(icon: PhosphorIconsRegular.roadHorizon, label: 'Sayohatlar', badge: 'YANGI'),
    ];

    await tester.pumpWidget(
      wrap(DsBottomNav(items: long, selectedIndex: 0, onChanged: (_) {}), width: 320),
    );

    expect(tester.takeException(), isNull);
  });
  group('sliding pill', () {
    Rect pill(WidgetTester tester) => tester.getRect(
      find.descendant(of: find.byType(DsBottomNav), matching: find.byType(DecoratedBox)).first,
    );

    Widget host(ValueChanged<int> onChanged, {int selectedIndex = 0}) =>
        wrap(DsBottomNav(items: _items, selectedIndex: selectedIndex, onChanged: onChanged));

    testWidgets('a tap reports the index once, not again from the cancelled drag', (tester) async {
      final taps = <int>[];
      await tester.pumpWidget(host(taps.add));

      await tester.tap(find.text('Trips'));
      await tester.pumpAndSettle();

      expect(taps, [3]);
    });

    testWidgets('a slow drag tracks the finger and settles on the nearest tab', (tester) async {
      final taps = <int>[];
      await tester.pumpWidget(host(taps.add));
      final start = tester.getCenter(find.text('Main'));
      final target = tester.getCenter(find.text('Events'));

      final gesture = await tester.startGesture(start);
      await gesture.moveBy(const Offset(20, 0));
      await tester.pump(const Duration(milliseconds: 300));
      await gesture.moveTo(Offset(target.dx, start.dy));
      await tester.pump(const Duration(milliseconds: 300));
      expect(pill(tester).center.dx, moreOrLessEquals(target.dx, epsilon: 2));

      await gesture.up();
      await tester.pumpAndSettle();
      expect(taps, [2]);
    });

    testWidgets('a flick advances one tab past the finger', (tester) async {
      final taps = <int>[];
      await tester.pumpWidget(host(taps.add));

      // 40px is under half a slot, so only the flick rule reaches the next tab.
      final gesture = await tester.startGesture(tester.getCenter(find.text('Main')));
      for (var i = 1; i <= 4; i++) {
        await gesture.moveBy(const Offset(10, 0), timeStamp: Duration(milliseconds: 16 * i));
      }
      await gesture.up(timeStamp: const Duration(milliseconds: 70));
      await tester.pumpAndSettle();

      expect(taps, [1]);
    });

    testWidgets('the pill lifts while dragged and settles back on release', (tester) async {
      await tester.pumpWidget(host((_) {}));
      final resting = pill(tester).width;

      final gesture = await tester.startGesture(tester.getCenter(find.text('Main')));
      await gesture.moveBy(const Offset(30, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(pill(tester).width, moreOrLessEquals(resting * 1.1, epsilon: 0.5));

      await gesture.up();
      await tester.pumpAndSettle();
      expect(pill(tester).width, moreOrLessEquals(resting, epsilon: 0.01));
    });

    testWidgets('glides back when the parent keeps the old selection', (tester) async {
      await tester.pumpWidget(host((_) {}));
      final home = tester.getCenter(find.text('Main')).dx;

      await tester.tap(find.text('Events'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 380));
      expect(pill(tester).center.dx, moreOrLessEquals(tester.getCenter(find.text('Events')).dx));

      await tester.pumpAndSettle();
      expect(pill(tester).center.dx, moreOrLessEquals(home, epsilon: 0.5));
    });

    testWidgets('follows an external selection change', (tester) async {
      await tester.pumpWidget(host((_) {}));
      await tester.pumpWidget(host((_) {}, selectedIndex: 3));
      await tester.pumpAndSettle();

      expect(pill(tester).center.dx, moreOrLessEquals(tester.getCenter(find.text('Trips')).dx));
    });

    testWidgets('a vertical swipe on the bar selects nothing', (tester) async {
      final taps = <int>[];
      await tester.pumpWidget(host(taps.add));
      final home = tester.getCenter(find.text('Main')).dx;

      final gesture = await tester.startGesture(tester.getCenter(find.text('Events')));
      await gesture.moveBy(const Offset(0, -60));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(taps, isEmpty);
      expect(pill(tester).center.dx, moreOrLessEquals(home, epsilon: 0.5));
    });

    testWidgets('a confirmed pick lands on time instead of restarting the glide', (tester) async {
      var selected = 0;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) =>
              host((i) => setState(() => selected = i), selectedIndex: selected),
        ),
      );

      await tester.tap(find.text('Trips'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 380));

      expect(pill(tester).center.dx, moreOrLessEquals(tester.getCenter(find.text('Trips')).dx));
    });

    testWidgets('folding mid-drag still follows later selection changes', (tester) async {
      Widget bar({required bool collapsed, required int selected}) => wrap(
        DsBottomNav(
          items: _items,
          selectedIndex: selected,
          onChanged: (_) {},
          collapsed: collapsed,
        ),
      );
      await tester.pumpWidget(bar(collapsed: false, selected: 0));
      final gesture = await tester.startGesture(tester.getCenter(find.text('Main')));
      await gesture.moveBy(const Offset(30, 0));
      await tester.pump();

      await tester.pumpWidget(bar(collapsed: true, selected: 0));
      await tester.pumpAndSettle();
      await gesture.up();
      await tester.pumpWidget(bar(collapsed: false, selected: 2));
      await tester.pumpAndSettle();

      final pillRect = pill(tester);
      expect(pillRect.center.dx, moreOrLessEquals(tester.getCenter(find.text('Events')).dx));
      expect(
        pillRect.width,
        moreOrLessEquals(tester.getSize(find.byType(DsBottomNav)).width / 4 - 2, epsilon: 2),
      );
    });

    testWidgets('a single-item bar never stays lifted', (tester) async {
      await tester.pumpWidget(
        wrap(DsBottomNav(items: _items.sublist(0, 1), selectedIndex: 0, onChanged: (_) {})),
      );
      final resting = pill(tester).width;

      await tester.drag(find.text('Main'), const Offset(60, 0));
      await tester.pumpAndSettle();

      expect(pill(tester).width, moreOrLessEquals(resting, epsilon: 0.01));
    });

    testWidgets('glide frames rebuild the tabs only when the lit tab changes', (tester) async {
      var builds = 0;
      final counted = [
        for (final item in _items)
          DsBottomNavItem(
            icon: item.icon,
            label: item.label,
            glyph: (color, size) {
              builds++;
              return SizedBox.square(dimension: size);
            },
          ),
      ];
      await tester.pumpWidget(
        wrap(DsBottomNav(items: counted, selectedIndex: 0, onChanged: (_) {})),
      );
      builds = 0;

      await tester.tap(find.text('Trips'));
      for (var frame = 0; frame < 24; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
      }

      // Main -> Trips lights three tabs in turn; four glyphs per rebuild.
      expect(builds, lessThanOrEqualTo(3 * counted.length));
      await tester.pumpAndSettle();
    });

    testWidgets('right-to-left taps map to the mirrored tab', (tester) async {
      final taps = <int>[];
      await tester.pumpWidget(
        wrap(
          Directionality(
            textDirection: TextDirection.rtl,
            child: DsBottomNav(items: _items, selectedIndex: 0, onChanged: taps.add),
          ),
        ),
      );

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();

      expect(taps, [1]);
    });
  });

  group('fold', () {
    DsBottomNav nav({
      bool? collapsed,
      int selectedIndex = 1,
      VoidCallback? onExpand,
      ValueChanged<int>? onChanged,
      List<DsBottomNavItem> items = _items,
    }) => DsBottomNav(
      items: items,
      selectedIndex: selectedIndex,
      onChanged: onChanged ?? (_) {},
      action: const DsBottomNavAction(
        icon: Icon(PhosphorIconsRegular.sparkle),
        label: 'AI',
        onPressed: _noop,
      ),
      collapsed: collapsed,
      onExpand: onExpand,
    );

    testWidgets('folds to the selected tab and the action, then unfolds', (tester) async {
      await tester.pumpWidget(wrap(nav(collapsed: false)));
      expect(find.text('Main'), findsOneWidget);

      await tester.pumpWidget(wrap(nav(collapsed: true)));
      await tester.pumpAndSettle();
      expect(find.text('Main'), findsNothing);
      expect(find.text('NEW'), findsNothing);
      expect(find.text('AI'), findsNothing, reason: 'the folded action is icon only');
      expect(find.bySemanticsLabel('Profile'), findsOneWidget);

      await tester.pumpWidget(wrap(nav(collapsed: false)));
      await tester.pumpAndSettle();
      expect(find.text('Main'), findsOneWidget);
      expect(find.text('AI'), findsOneWidget);
    });

    testWidgets('a tap on the folded pill expands instead of switching tabs', (tester) async {
      var expands = 0;
      final taps = <int>[];
      await tester.pumpWidget(
        wrap(nav(collapsed: true, onExpand: () => expands++, onChanged: taps.add)),
      );
      await tester.tap(find.bySemanticsLabel('Profile'));
      await tester.pump();
      expect(expands, 1);
      expect(taps, isEmpty);
    });

    testWidgets('the gap beside the folded pill passes taps to the page', (tester) async {
      var pageTaps = 0;
      Widget page(bool collapsed) => MaterialApp(
        theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
        home: DsScaleScope.fixed(
          scale: 1,
          child: Scaffold(
            extendBody: true,
            body: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => pageTaps++,
              child: const SizedBox.expand(),
            ),
            bottomNavigationBar: nav(collapsed: collapsed),
          ),
        ),
      );

      await tester.pumpWidget(page(true));
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getCenter(find.byType(DsBottomNav)));
      expect(pageTaps, 1);

      await tester.pumpWidget(page(false));
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getCenter(find.byType(DsBottomNav)));
      expect(pageTaps, 1, reason: 'the expanded pill owns the same spot');
    });

    testWidgets('right-to-left folds onto the right edge', (tester) async {
      await tester.pumpWidget(
        wrap(Directionality(textDirection: TextDirection.rtl, child: nav(collapsed: true))),
      );
      await tester.pumpAndSettle();
      final bar = tester.getRect(find.byType(DsBottomNav));
      expect(tester.getCenter(find.bySemanticsLabel('Profile')).dx, greaterThan(bar.center.dx));
      expect(tester.getCenter(find.bySemanticsLabel('AI')).dx, lessThan(bar.center.dx));
    });

    testWidgets('folds with nothing selected', (tester) async {
      await tester.pumpWidget(wrap(nav(collapsed: false, selectedIndex: -1)));
      await tester.pumpWidget(wrap(nav(collapsed: true, selectedIndex: -1)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('animation frames do not rebuild the tabs', (tester) async {
      var builds = 0;
      final counted = [
        for (final item in _items)
          DsBottomNavItem(
            icon: item.icon,
            label: item.label,
            badge: item.badge,
            glyph: (color, size) {
              builds++;
              return SizedBox.square(dimension: size);
            },
          ),
      ];
      await tester.pumpWidget(wrap(nav(collapsed: false, items: counted)));
      await tester.pumpWidget(wrap(nav(collapsed: true, items: counted)));
      final afterFlip = builds;

      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(builds, afterFlip);
      await tester.pumpAndSettle();
    });

    testWidgets('never overflows mid-fold on a small phone with large type', (tester) async {
      await tester.pumpWidget(wrap(nav(collapsed: false), scale: DsTypeScale.large, width: 320));
      await tester.pumpWidget(wrap(nav(collapsed: true), scale: DsTypeScale.large, width: 320));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.takeException(), isNull);
      }
      await tester.pumpAndSettle();
    });

    testWidgets('reduced motion jumps straight to the end state', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await tester.pumpWidget(wrap(nav(collapsed: false)));
      await tester.pumpWidget(wrap(nav(collapsed: true)));
      await tester.pump();
      expect(find.text('Main'), findsNothing);
      expect(find.text('AI'), findsNothing);
    });

    group('under a DsCollapsibleNav', () {
      Widget scoped({Object? resetKey}) => MaterialApp(
        theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
        home: DsScaleScope.fixed(
          scale: 1,
          child: DsCollapsibleNav(
            resetKey: resetKey,
            child: Scaffold(
              body: ListView(children: const [SizedBox(height: 3000)]),
              bottomNavigationBar: nav(),
            ),
          ),
        ),
      );

      testWidgets('scrolling folds it and a tap on the pill unfolds it', (tester) async {
        await tester.pumpWidget(scoped());
        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await tester.pumpAndSettle();
        expect(find.text('Main'), findsNothing);

        await tester.tap(find.bySemanticsLabel('Profile'));
        await tester.pumpAndSettle();
        expect(find.text('Main'), findsOneWidget);
      });

      testWidgets('a new resetKey unfolds it without a build-phase error', (tester) async {
        await tester.pumpWidget(scoped(resetKey: 0));
        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await tester.pumpAndSettle();

        await tester.pumpWidget(scoped(resetKey: 1));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Main'), findsOneWidget);
      });
    });
  });
}

void _noop() {}
