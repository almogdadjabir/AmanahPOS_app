import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(
  WidgetTester tester, {
  String? prefix,
  String? initialValue,
  bool obscureText = false,
  VoidCallback? onToggleObscure,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
      home: DsScaleScope(
        child: Scaffold(
          body: Center(
            child: DsTextInput(
              label: 'Phone Number',
              prefixText: prefix,
              initialValue: initialValue,
              obscureText: obscureText,
              onToggleObscure: onToggleObscure,
              onChanged: (_) {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('the keyboard opens on the first tap', () {
    // Showing the prefix must not move the field in the tree: re-parenting an
    // EditableText tears down its input connection, so focus lands but the
    // keyboard only appears on a second tap.
    testWidgets('with a prefix', (tester) async {
      await _pump(tester, prefix: '+998');
      await tester.tap(find.byType(DsTextInput));
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);
    });

    testWidgets('without a prefix', (tester) async {
      await _pump(tester);
      await tester.tap(find.byType(DsTextInput));
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);
    });
  });

  testWidgets('the prefix shows only once the field expands', (tester) async {
    await _pump(tester, prefix: '+998');
    expect(find.text('+998'), findsNothing);

    await tester.tap(find.byType(DsTextInput));
    await tester.pumpAndSettle();
    expect(find.text('+998'), findsOneWidget);
  });

  testWidgets('initialValue seeds the field', (tester) async {
    await _pump(tester, initialValue: '901234567');
    expect(find.text('901234567'), findsOneWidget);
  });

  testWidgets('the reveal toggle replaces the clear button', (tester) async {
    var toggles = 0;
    await _pump(tester, obscureText: true, onToggleObscure: () => toggles++);
    await tester.enterText(find.byType(EditableText), 'secret123');
    await tester.pumpAndSettle();

    expect(find.byIcon(PhosphorIconsFill.xCircle), findsNothing);
    await tester.tap(find.byIcon(PhosphorIconsFill.eye));
    expect(toggles, 1);
  });
}
