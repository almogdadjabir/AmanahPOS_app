import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _open(WidgetTester tester, {bool? isDismissible}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => isDismissible == null
              ? showDsSheet<void>(context, builder: (_) => const Text('sheet'))
              : showDsSheet<void>(
                  context,
                  isDismissible: isDismissible,
                  builder: (_) => const Text('sheet'),
                ),
          child: const Text('open'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a tap on the backdrop closes the sheet by default', (tester) async {
    await _open(tester);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.text('sheet'), findsNothing);
  });

  testWidgets('a mandatory sheet ignores backdrop taps', (tester) async {
    await _open(tester, isDismissible: false);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.text('sheet'), findsOneWidget);
  });

  testWidgets('a live dismissible gate blocks drag, backdrop and back until it opens', (t) async {
    final gate = ValueNotifier(false);
    addTearDown(gate.dispose);
    await t.pumpWidget(
      MaterialApp(
        theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDsSheet<void>(
              context,
              dismissible: gate,
              builder: (_) => const SizedBox(height: 300, child: Text('sheet')),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();

    await t.drag(find.text('sheet'), const Offset(0, 500));
    await t.pumpAndSettle();
    await t.tapAt(const Offset(10, 10));
    await t.pumpAndSettle();
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('sheet'), findsOneWidget);

    gate.value = true;
    await t.pump();
    await t.drag(find.text('sheet'), const Offset(0, 500));
    await t.pumpAndSettle();
    expect(find.text('sheet'), findsNothing);
  });
}
