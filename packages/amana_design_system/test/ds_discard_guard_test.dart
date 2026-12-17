import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<NavigatorState> pump(WidgetTester t, {required bool dirty}) async {
    await t.pumpWidget(
      MaterialApp(
        theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => DsDiscardGuard(
                  isDirty: dirty,
                  title: 'Discard?',
                  discardLabel: 'Discard',
                  keepLabel: 'Keep editing',
                  child: const Scaffold(body: Text('form')),
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    return t.state<NavigatorState>(find.byType(Navigator));
  }

  testWidgets('clean form closes without asking', (t) async {
    final nav = await pump(t, dirty: false);
    await nav.maybePop();
    await t.pumpAndSettle();
    expect(find.text('form'), findsNothing);
    expect(find.text('Discard?'), findsNothing);
  });

  testWidgets('dirty form asks; keep editing stays', (t) async {
    final nav = await pump(t, dirty: true);
    await nav.maybePop();
    await t.pumpAndSettle();
    expect(find.text('Discard?'), findsOneWidget);
    await t.tap(find.text('Keep editing'));
    await t.pumpAndSettle();
    expect(find.text('form'), findsOneWidget);
  });

  testWidgets('dirty form asks; discard leaves', (t) async {
    final nav = await pump(t, dirty: true);
    await nav.maybePop();
    await t.pumpAndSettle();
    await t.tap(find.text('Discard'));
    await t.pumpAndSettle();
    expect(find.text('form'), findsNothing);
  });

  testWidgets('a programmatic pop (after save) never asks', (t) async {
    final nav = await pump(t, dirty: true);
    nav.pop();
    await t.pumpAndSettle();
    expect(find.text('form'), findsNothing);
    expect(find.text('Discard?'), findsNothing);
  });
}
