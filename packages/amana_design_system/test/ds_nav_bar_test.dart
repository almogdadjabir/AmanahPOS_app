import 'dart:ui' as ui;

import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Figma `header / default` on the 402 frame: 44pt toolbar, 8pt tail,
/// 16pt side inset, 60pt gutters leaving a 250pt title box.
const _statusBar = 62.0;

Widget _host({
  required Widget navBar,
  double width = 402,
  double scale = 1,
  double topInset = _statusBar,
}) => MediaQuery(
  data: MediaQueryData(
    size: Size(width, 874),
    padding: EdgeInsets.only(top: topInset),
  ),
  child: MaterialApp(
    theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
    home: DsScaleScope.fixed(
      scale: scale,
      child: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(width: width, child: navBar),
      ),
    ),
  ),
);

void main() {
  setUp(DsBackdropPerformance.resetForTest);

  testWidgets('reserves the status bar plus the 44pt toolbar and its 8pt tail', (tester) async {
    await tester.pumpWidget(_host(navBar: const DsNavBar(title: 'Accessibility')));

    expect(tester.getSize(find.byType(DsNavBar)).height, _statusBar + 52);
  });

  testWidgets('heightOf matches what the bar actually occupies', (tester) async {
    late double reported;
    await tester.pumpWidget(
      _host(
        navBar: Builder(
          builder: (context) {
            reported = DsNavBar.heightOf(context);
            return const DsNavBar(title: 'Accessibility');
          },
        ),
      ),
    );

    expect(reported, tester.getSize(find.byType(DsNavBar)).height);
  });

  testWidgets('leaves Figma\'s 250pt title box on the 402 frame', (tester) async {
    await tester.pumpWidget(_host(navBar: const DsNavBar(title: 'Accessibility')));

    // 402 - 2*16 inset - 2*60 gutter.
    expect(tester.getSize(find.text('Accessibility')).width, lessThanOrEqualTo(250));
    expect(tester.getSize(find.byType(DsText)).width, 250);
  });

  testWidgets('keeps the title centred on the frame whether or not there is a leading', (
    tester,
  ) async {
    await tester.pumpWidget(_host(navBar: const DsNavBar(title: 'Accessibility')));
    final bare = tester.getCenter(find.byType(DsText)).dx;

    await tester.pumpWidget(
      _host(
        navBar: DsNavBar(
          title: 'Accessibility',
          leading: DsButton.neutral(
            onPressed: () {},
            icon: Icons.chevron_left,
            semanticLabel: 'Back',
            isElevated: true,
          ),
        ),
      ),
    );

    expect(tester.getCenter(find.byType(DsText)).dx, bare);
    expect(bare, tester.getCenter(find.byType(DsNavBar)).dx);
  });

  testWidgets('truncates a long title on one line rather than growing the bar', (tester) async {
    await tester.pumpWidget(
      _host(navBar: const DsNavBar(title: 'A title far too long to fit inside the toolbar')),
    );

    expect(tester.getSize(find.byType(DsNavBar)).height, _statusBar + 52);
    final text = tester.widget<Text>(
      find.descendant(of: find.byType(DsText), matching: find.byType(Text)),
    );
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
  });

  testWidgets('a subtitle stacks under the title without growing the bar', (tester) async {
    await tester.pumpWidget(
      _host(
        navBar: const DsNavBar(title: 'Khiva - Samarkand', subtitle: '7 August'),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(DsNavBar)).height, _statusBar + 52);
    final title = tester.getRect(find.text('Khiva - Samarkand'));
    final subtitle = tester.getRect(find.text('7 August'));
    expect(subtitle.top, title.bottom);
    expect(title.center.dx, subtitle.center.dx);
    expect((title.top + subtitle.bottom) / 2, closeTo(_statusBar + 22, 0.01));
  });

  testWidgets('a wrapping title with a short text keeps the standard bar height', (tester) async {
    await tester.pumpWidget(_host(navBar: const DsNavBar(title: 'Search', wrapTitle: true)));

    expect(tester.getSize(find.byType(DsNavBar)).height, _statusBar + 52);
  });

  testWidgets('a wrapping title moves a long route to a second line and grows the bar', (
    tester,
  ) async {
    const route = 'Toshkent Janubiy - Samarqand Markaziy';
    await tester.pumpWidget(
      _host(
        navBar: const DsNavBar(title: route, subtitle: '23 October', wrapTitle: true),
      ),
    );

    expect(tester.takeException(), isNull);
    final text = tester.widget<Text>(find.text(route));
    expect(text.maxLines, 2);

    final bar = tester.getRect(find.byType(DsNavBar));
    final title = tester.getRect(find.text(route));
    final subtitle = tester.getRect(find.text('23 October'));
    expect(title.height, greaterThan(subtitle.height * 1.5));
    expect(subtitle.top, title.bottom);
    expect(title.top, greaterThanOrEqualTo(_statusBar));
    expect(subtitle.bottom, lessThanOrEqualTo(bar.bottom - 8));
    expect(bar.height, greaterThan(_statusBar + 52));
  });

  testWidgets('scales the toolbar with the frame, not the status bar inset', (tester) async {
    await tester.pumpWidget(_host(navBar: const DsNavBar(title: 'Accessibility'), scale: 0.9));

    // The status bar is a hardware inset; only the design's own 44+8 scales.
    expect(tester.getSize(find.byType(DsNavBar)).height, closeTo(_statusBar + 52 * 0.9, 0.01));
  });

  testWidgets('blurs progressively, strongest at the screen edge, gone at its own edge', (
    tester,
  ) async {
    await tester.pumpWidget(_host(navBar: const DsNavBar(title: 'Accessibility')));

    final bands = tester.widgetList<BackdropFilter>(find.byType(BackdropFilter)).toList();
    final rects = [
      for (final b in find.byType(BackdropFilter).evaluate())
        tester.getRect(find.byWidget(b.widget)),
    ];
    final sigmas = [for (final b in bands) b.filter];

    expect(bands, hasLength(12));
    expect(find.byType(BackdropGroup), findsOneWidget, reason: 'one shared backdrop read');
    expect(bands.every((b) => b.enabled), isTrue);
    // Bands tile the bar edge to edge: no gap, no overlap, so no visible seam.
    for (var i = 1; i < rects.length; i++) {
      expect(rects[i].top, closeTo(rects[i - 1].bottom, 0.01));
    }
    expect(rects.first.top, 0);
    expect(rects.last.bottom, closeTo(_statusBar + 52, 0.01));
    expect(sigmas.first, ui.ImageFilter.blur(sigmaX: 8 * 11.5 / 12, sigmaY: 8 * 11.5 / 12));
    expect(sigmas.last, ui.ImageFilter.blur(sigmaX: 8 * 0.5 / 12, sigmaY: 8 * 0.5 / 12));
  });

  testWidgets('honours blur: false', (tester) async {
    await tester.pumpWidget(_host(navBar: const DsNavBar(title: 'Accessibility', blur: false)));

    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('debug builds skip the blur unless a test opts in', (tester) async {
    DsBackdropPerformance.debugDrawBlur = false;
    addTearDown(() => DsBackdropPerformance.debugDrawBlur = true);

    await tester.pumpWidget(_host(navBar: const DsNavBar(title: 'Accessibility')));

    expect(find.byType(BackdropFilter), findsNothing);
    expect(tester.getSize(find.byType(DsNavBar)).height, _statusBar + 52);
  });

  testWidgets('drops the blur once the device has proven it cannot afford it', (tester) async {
    DsBackdropPerformance.degradeForTest();

    await tester.pumpWidget(_host(navBar: const DsNavBar(title: 'Accessibility')));

    expect(find.byType(BackdropFilter), findsNothing);
    // The bar still occupies the same space — degrading is a paint decision.
    expect(tester.getSize(find.byType(DsNavBar)).height, _statusBar + 52);
  });

  testWidgets('a degraded bar still hides the content scrolling under it', (tester) async {
    DsBackdropPerformance.degradeForTest();

    await tester.pumpWidget(_host(navBar: const DsNavBar(title: 'Accessibility')));

    final box = tester.widget<DecoratedBox>(
      find.descendant(of: find.byType(DsNavBar), matching: find.byType(DecoratedBox)).first,
    );
    final colors = ((box.decoration as BoxDecoration).gradient! as LinearGradient).colors;
    expect(colors.first.a, greaterThanOrEqualTo(0.9));
  });

  testWidgets('showTitle fades the title in and keeps it out of semantics while hidden', (
    tester,
  ) async {
    double opacity() => tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity;

    await tester.pumpWidget(_host(navBar: const DsNavBar(title: 'Pay', showTitle: false)));
    expect(opacity(), 0);
    expect(find.bySemanticsLabel('Pay'), findsNothing);

    await tester.pumpWidget(_host(navBar: const DsNavBar(title: 'Pay')));
    await tester.pumpAndSettle();
    expect(opacity(), 1);
    expect(find.bySemanticsLabel('Pay'), findsOneWidget);
  });

  group('DsNavBarOverlay', () {
    Widget overlay(Widget child) => MediaQuery(
      data: const MediaQueryData(
        size: Size(402, 874),
        padding: EdgeInsets.only(top: _statusBar, bottom: 34),
      ),
      child: MaterialApp(
        theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
        home: DsNavBarOverlay(
          navBar: const DsNavBar(title: 'History'),
          child: child,
        ),
      ),
    );

    testWidgets('lays the bar over the content so it scrolls under the blur', (tester) async {
      await tester.pumpWidget(
        overlay(
          ListView(
            children: [for (var i = 0; i < 40; i++) SizedBox(height: 60, child: Text('row $i'))],
          ),
        ),
      );

      // The list owns the whole screen; only its padding keeps row 0 below the bar.
      expect(tester.getTopLeft(find.byType(ListView)).dy, 0);
      expect(tester.getTopLeft(find.text('row 0')).dy, _statusBar + 52);

      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pump();
      expect(tester.getTopLeft(find.text('row 2')).dy, lessThan(_statusBar + 52));
      expect(find.byType(BackdropFilter), findsNWidgets(12));
    });

    testWidgets('hands the content the bar height as its top inset, keeps the rest', (
      tester,
    ) async {
      late EdgeInsets padding;
      await tester.pumpWidget(
        overlay(
          Builder(
            builder: (context) {
              padding = MediaQuery.paddingOf(context);
              return const SizedBox.expand();
            },
          ),
        ),
      );

      expect(padding.top, _statusBar + 52);
      expect(padding.bottom, 34);
    });

    testWidgets('screen readers reach the bar before the content under it', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(402, 874),
            padding: EdgeInsets.only(top: _statusBar),
          ),
          child: MaterialApp(
            theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
            home: DsNavBarOverlay(
              navBar: DsNavBar(
                title: 'History',
                leading: DsBackButton(onPressed: () {}),
              ),
              child: ListView(children: const [Text('row 0'), Text('row 1')]),
            ),
          ),
        ),
      );

      final order = <String>[];
      void walk(SemanticsNode node) {
        if (node.label.isNotEmpty) order.add(node.label);
        for (final child in node.debugListChildrenInOrder(DebugSemanticsDumpOrder.traversalOrder)) {
          walk(child);
        }
      }

      walk(tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!);
      expect(order, containsAll(<String>['History', 'Back', 'row 0']), reason: '$order');
      expect(order.indexOf('History'), lessThan(order.indexOf('row 0')));
      expect(order.indexOf('Back'), lessThan(order.indexOf('row 0')));
      handle.dispose();
    });

    testWidgets('a SafeArea in the content starts below the bar', (tester) async {
      await tester.pumpWidget(overlay(const SafeArea(child: Text('body'))));

      expect(tester.getTopLeft(find.text('body')).dy, _statusBar + 52);
    });
  });

  group('DsBackButton', () {
    testWidgets('renders the bold caret in an elevated md neutral button', (tester) async {
      await tester.pumpWidget(
        _host(
          navBar: DsNavBar(
            title: '',
            leading: DsBackButton(onPressed: () {}),
          ),
        ),
      );

      expect(find.byIcon(PhosphorIconsBold.caretLeft), findsOneWidget);
      expect(tester.getSize(find.byType(DsButton)), const Size(44, 44));
      expect(tester.getSize(find.byIcon(PhosphorIconsBold.caretLeft)), const Size(24, 24));
    });

    testWidgets('fires onPressed and defaults its label to the Material back tooltip', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(
          navBar: DsNavBar(
            title: '',
            leading: DsBackButton(onPressed: () => taps++),
          ),
        ),
      );

      await tester.tap(find.byType(DsBackButton));
      expect(taps, 1);
      expect(find.bySemanticsLabel('Back'), findsOneWidget);
    });

    testWidgets('keeps a caller label and size', (tester) async {
      await tester.pumpWidget(
        _host(
          navBar: DsNavBar(
            title: '',
            leading: DsBackButton(
              onPressed: () {},
              semanticLabel: 'Go back',
              size: DsButtonSize.lg,
            ),
          ),
        ),
      );

      expect(find.bySemanticsLabel('Go back'), findsOneWidget);
      expect(tester.widget<DsButton>(find.byType(DsButton)).size, DsButtonSize.lg);
    });
  });
}
