import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/core/responsive/adaptive_sheet.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<BuildContext> _host(WidgetTester t) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  late BuildContext ctx;
  await t.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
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
  testWidgets('a tap above the card closes it', (t) async {
    final ctx = await _host(t);
    showAdaptivePanel<void>(ctx, builder: (_) => const Text('body'));
    await t.pumpAndSettle();
    await t.tapAt(const Offset(195, 60));
    await t.pumpAndSettle();

    expect(find.text('body'), findsNothing);
  });

  testWidgets('content sits two 16s in: card margin and card padding', (
    t,
  ) async {
    final ctx = await _host(t);
    showAdaptivePanel<void>(ctx, builder: (_) => const Text('body'));
    await t.pumpAndSettle();

    expect(
      t.getTopLeft(find.text('body')).dx,
      closeTo(ctx.ds.space.md * 2, 0.5),
    );
    expect(find.byKey(const ValueKey('sheet-handle')), findsOneWidget);
  });

  testWidgets('a locked card ignores the tap until unlocked', (t) async {
    final ctx = await _host(t);
    final open = ValueNotifier(false);
    addTearDown(open.dispose);
    showAdaptivePanel<void>(
      ctx,
      dismissible: open,
      builder: (_) => const Text('body'),
    );
    await t.pumpAndSettle();
    await t.tapAt(const Offset(195, 60));
    await t.pumpAndSettle();
    expect(find.text('body'), findsOneWidget);

    open.value = true;
    await t.pump();
    await t.tapAt(const Offset(195, 60));
    await t.pumpAndSettle();
    expect(find.text('body'), findsNothing);
  });
}
