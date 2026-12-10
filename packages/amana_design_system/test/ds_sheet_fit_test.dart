import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<BuildContext> _host(WidgetTester t) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  t.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  t.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(t.view.reset);
  late BuildContext ctx;
  await t.pumpWidget(
    MaterialApp(
      theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
      home: Builder(
        builder: (c) {
          ctx = c;
          return const SizedBox.expand();
        },
      ),
    ),
  );
  return ctx;
}

void main() {
  testWidgets('a tap above a confirm sheet cancels it', (t) async {
    final ctx = await _host(t);
    final result = showDsConfirmSheet(ctx, title: 'Sure?', confirmLabel: 'Yes', cancelLabel: 'No');
    await t.pumpAndSettle();
    await t.tapAt(const Offset(195, 80));
    await t.pumpAndSettle();

    expect(find.text('Sure?'), findsNothing);
    expect(await result, isFalse);
  });

  testWidgets('confirm sheet text sits two 16s from the screen edge', (t) async {
    final ctx = await _host(t);
    showDsConfirmSheet(ctx, title: 'Sure?', confirmLabel: 'Yes', cancelLabel: 'No');
    await t.pumpAndSettle();

    expect(t.getTopLeft(find.text('Sure?')).dx, closeTo(ctx.ds.space.md * 2, 0.5));
  });

  testWidgets('the tallest sheet still leaves a strip to tap', (t) async {
    final ctx = await _host(t);
    const key = Key('body');
    showDsSheet<void>(ctx, builder: (_) => const SizedBox(key: key, height: 4000));
    await t.pumpAndSettle();

    expect(t.getTopLeft(find.byKey(key)).dy, greaterThanOrEqualTo(47 + 48));
    await t.tapAt(const Offset(195, 70));
    await t.pumpAndSettle();
    expect(find.byKey(key), findsNothing);
  });

  testWidgets('a calendar in a sheet adds no inset of its own', (t) async {
    final ctx = await _host(t);
    showDsSheet<void>(
      ctx,
      builder: (_) => DsCalendar.range(
        weekdayLabels: const ['S', 'M', 'T', 'W', 'T', 'F', 'S'],
        days: [for (var d = 1; d <= 7; d++) DsCalendarDay(date: DateTime(2026, 12, d))],
        onDaySelected: (_) {},
      ),
    );
    await t.pumpAndSettle();

    final box = t.widget<Container>(
      find.descendant(of: find.byType(DsCalendar), matching: find.byType(Container)).first,
    );
    expect(box.padding, EdgeInsets.zero);
  });
}
