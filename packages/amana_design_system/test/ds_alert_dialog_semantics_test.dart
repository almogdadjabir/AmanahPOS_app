import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the dialog title is a heading with a level and names the dialog', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
        home: Scaffold(
          body: DsAlertDialog(
            title: 'Remove card?',
            actions: [DsButton.primary(label: 'Remove', onPressed: () {})],
          ),
        ),
      ),
    );

    final title = find.semantics.byLabel('Remove card?').evaluate().single;
    expect(title.headingLevel, greaterThan(0));
    expect(find.semantics.byFlag(SemanticsFlag.isHeader).evaluate().map((n) => n.label), [
      'Remove card?',
    ]);
    expect(find.semantics.byFlag(SemanticsFlag.namesRoute).evaluate().map((n) => n.label), [
      'Remove card?',
    ]);

    semantics.dispose();
  });
}
