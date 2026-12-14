import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<BuildContext> _pump(WidgetTester tester, {Widget? child}) async {
  late BuildContext context;
  await tester.pumpWidget(
    MaterialApp(
      theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
      home: Builder(
        builder: (c) {
          context = c;
          return Center(child: child);
        },
      ),
    ),
  );
  return context;
}

void main() {
  testWidgets('an icon tile is a small solid square with an on-accent glyph', (tester) async {
    final context = await _pump(
      tester,
      child: const DsIconTile(PhosphorIconsFill.printer, tone: DsIconTileTone.blue),
    );
    final box = tester.widget<Container>(
      find.descendant(of: find.byType(DsIconTile), matching: find.byType(Container)),
    );
    final fill = (box.decoration! as ShapeDecoration).color!;
    expect(fill, context.ds.color.systemInfoBackgroundPrimary);
    expect(fill.a, 1);
    expect(tester.widget<Icon>(find.byType(Icon)).color, context.ds.color.globalForegroundOnAccent);
    expect(tester.getSize(find.byType(DsIconTile)).width, lessThan(40));
  });

  testWidgets('the action sheet resolves true on the action, false on cancel', (tester) async {
    final context = await _pump(tester);
    Future<bool> open() => showDsActionSheet(
      context,
      message: 'why',
      actionLabel: 'Sign out',
      cancelLabel: 'Cancel',
      isDestructive: true,
    );

    final first = open();
    await tester.pumpAndSettle();
    expect(find.text('why'), findsOneWidget);
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(await first, isTrue);

    final second = open();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await second, isFalse);
  });

  testWidgets('the progress HUD blocks back and taps until it is closed', (tester) async {
    final context = await _pump(tester);
    final hud = showDsProgressHud(context, label: 'Signing out');
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Signing out'), findsOneWidget);
    expect(find.byType(DsSpinner), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Signing out'), findsOneWidget);

    hud.close();
    hud.close(); // a second close is harmless
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Signing out'), findsNothing);
  });
}
