// The loading -> settled sequence: that the badge actually travels from the
// centre to its upper resting place, that the reveal finishes inside its 600ms
// budget, and that it is skipped outright when the platform asks for reduced
// motion.
//
// The glyph field loops forever by design (Figma's cohort is
// `animation-iteration-count: infinite`), so nothing here may call
// pumpAndSettle while an animated DsStatusView is mounted — it would never
// return.
import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const double _height = 874;
const double _width = 402;

// Figma: dead centre while loading, 209.5 of 874 once settled.
const double _loadingCentre = _height / 2;
const double _settledCentre = 209.5;

const _content = Column(
  mainAxisSize: MainAxisSize.min,
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [DsText.title1('5 000 000')],
);

enum _Phase { loading, pending, success, failure }

Widget _host(_Phase phase, {bool reduceMotion = false}) => MaterialApp(
  theme: dsThemeData(mode: DsThemeMode.dark, scale: DsTypeScale.regular),
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: Scaffold(
      body: SizedBox.expand(
        child: switch (phase) {
          _Phase.loading => const DsStatusView.loading(semanticLabel: 'Processing'),
          _Phase.pending => const DsStatusView.pending(
            semanticLabel: 'Processing',
            content: _content,
            action: DsButton.primary(onPressed: null, label: 'Close'),
          ),
          _Phase.success => const DsStatusView.success(
            semanticLabel: 'Sent',
            content: _content,
            action: DsButton.primary(onPressed: null, label: 'Close'),
          ),
          _Phase.failure => const DsStatusView.failure(
            semanticLabel: 'Failed',
            action: DsButton.primary(onPressed: null, label: 'Close'),
          ),
        },
      ),
    ),
  ),
);

/// Pin the surface to the Figma frame so the measured geometry is exact.
void _surface(WidgetTester tester) {
  tester.view.physicalSize = const Size(_width, _height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// The badge is the only ShaderMask in the tree, and its travel is the most
/// direct read-out of transition progress.
double _badgeCentre(WidgetTester tester) {
  final top = tester.getTopLeft(find.byType(DsStatusView)).dy;
  return tester.getCenter(find.byType(ShaderMask).first).dy - top;
}

/// The badge glyph currently painted, read out of the badge's ShaderMask.
Icon _badgeIcon(WidgetTester tester) => tester.widget<Icon>(
  find.descendant(of: find.byType(ShaderMask).first, matching: find.byType(Icon)).first,
);

void main() {
  testWidgets('loading centres the badge and shows nothing else', (tester) async {
    _surface(tester);
    await tester.pumpWidget(_host(_Phase.loading));
    await tester.pump();

    expect(_badgeCentre(tester), closeTo(_loadingCentre, 1));
    expect(find.text('5 000 000'), findsNothing);
    expect(find.text('Close'), findsNothing);
  });

  testWidgets('settling walks the badge up to its Figma resting place', (tester) async {
    _surface(tester);
    await tester.pumpWidget(_host(_Phase.loading));
    await tester.pump();
    expect(_badgeCentre(tester), closeTo(_loadingCentre, 1));

    await tester.pumpWidget(_host(_Phase.success));
    await tester.pump();
    final start = _badgeCentre(tester);
    expect(start, closeTo(_loadingCentre, 1), reason: 'travel should start from centre');

    await tester.pump(const Duration(milliseconds: 250));
    final midway = _badgeCentre(tester);
    expect(midway, lessThan(start - 5), reason: 'badge should be moving up');
    expect(midway, greaterThan(_settledCentre), reason: 'and not there yet');

    await tester.pump(const Duration(milliseconds: 350));
    expect(_badgeCentre(tester), closeTo(_settledCentre, 1));
    expect(find.text('5 000 000'), findsOneWidget);
    expect(find.text('Close'), findsOneWidget);
  });

  testWidgets('the reveal completes within its 600ms budget', (tester) async {
    _surface(tester);
    await tester.pumpWidget(_host(_Phase.loading));
    await tester.pump();
    await tester.pumpWidget(_host(_Phase.success));
    await tester.pump(const Duration(milliseconds: 600));

    final atBudget = _badgeCentre(tester);
    await tester.pump(const Duration(seconds: 2));

    expect(_badgeCentre(tester), closeTo(atBudget, 0.5), reason: 'should be settled');
    expect(atBudget, closeTo(_settledCentre, 1));
  });

  testWidgets('failure settles to the same place as success', (tester) async {
    _surface(tester);
    await tester.pumpWidget(_host(_Phase.loading));
    await tester.pump();
    await tester.pumpWidget(_host(_Phase.failure));
    await tester.pump(const Duration(milliseconds: 700));

    expect(_badgeCentre(tester), closeTo(_settledCentre, 1));
    expect(find.text('Close'), findsOneWidget);
    // The error frame carries no content.
    expect(find.text('5 000 000'), findsNothing);
  });

  testWidgets('pending settles like the others but keeps the loading badge', (tester) async {
    _surface(tester);
    await tester.pumpWidget(_host(_Phase.loading));
    await tester.pump();
    final loadingIcon = _badgeIcon(tester);

    await tester.pumpWidget(_host(_Phase.pending));
    await tester.pump(const Duration(milliseconds: 700));

    // It travels to the same resting place and brings its content in,
    expect(_badgeCentre(tester), closeTo(_settledCentre, 1));
    expect(find.text('5 000 000'), findsOneWidget);
    expect(find.text('Close'), findsOneWidget);

    // but nothing resolved, so the clock and its warning colour stay put.
    final settledIcon = _badgeIcon(tester);
    expect(settledIcon.icon, loadingIcon.icon);
    expect(settledIcon.color, loadingIcon.color);
  });

  testWidgets('success swaps the badge, pending does not', (tester) async {
    _surface(tester);
    await tester.pumpWidget(_host(_Phase.loading));
    await tester.pump();
    final loadingIcon = _badgeIcon(tester);

    await tester.pumpWidget(_host(_Phase.success));
    await tester.pump(const Duration(milliseconds: 700));

    final settledIcon = _badgeIcon(tester);
    expect(settledIcon.icon, isNot(loadingIcon.icon));
    expect(settledIcon.color, isNot(loadingIcon.color));
  });

  testWidgets('reduced motion jumps straight to the settled state', (tester) async {
    _surface(tester);
    await tester.pumpWidget(_host(_Phase.loading, reduceMotion: true));
    await tester.pump();
    expect(_badgeCentre(tester), closeTo(_loadingCentre, 1));

    await tester.pumpWidget(_host(_Phase.success, reduceMotion: true));
    await tester.pump();

    // No frames elapsed, yet the badge is already home.
    expect(_badgeCentre(tester), closeTo(_settledCentre, 1));
    expect(find.text('5 000 000'), findsOneWidget);
  });

  testWidgets('reduced motion leaves no ticker running', (tester) async {
    _surface(tester);
    await tester.pumpWidget(_host(_Phase.success, reduceMotion: true));
    await tester.pump();

    // With the wave stopped the tree is quiescent, so this returns instead of
    // hanging — the inverse of the animated case.
    await tester.pumpAndSettle();
    expect(find.byType(DsStatusView), findsOneWidget);
  });

  testWidgets('going back to loading returns the badge to the centre', (tester) async {
    _surface(tester);
    await tester.pumpWidget(_host(_Phase.success));
    await tester.pump(const Duration(milliseconds: 700));
    expect(_badgeCentre(tester), closeTo(_settledCentre, 1));

    await tester.pumpWidget(_host(_Phase.loading));
    await tester.pump(const Duration(milliseconds: 700));

    expect(_badgeCentre(tester), closeTo(_loadingCentre, 1));
    expect(find.text('5 000 000'), findsNothing);
  });

  testWidgets('the wave keeps repainting the field while loading', (tester) async {
    _surface(tester);
    await tester.pumpWidget(_host(_Phase.loading));
    await tester.pump();

    // A repeating controller means frames keep being scheduled indefinitely.
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.binding.hasScheduledFrame, isTrue);
    }
    expect(tester.takeException(), isNull);
  });
}
