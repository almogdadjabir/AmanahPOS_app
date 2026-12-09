// A rejected code is the common unhappy path, and Figma's `fail` state leaves
// the digits in place for the user to backspace. That only works if the
// keyboard is still up, so it has to survive submit and validation.
//
// The trap: `readOnly` looks like the obvious way to lock the field while a
// code is checked, but EditableText gates its platform input connection on
// `!readOnly`, so setting it tears the keyboard down. The field freezes with a
// formatter instead.
import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(String value, {required bool isLoading, ValueChanged<String>? onChanged}) =>
    MaterialApp(
      theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
      home: Scaffold(
        body: Center(
          child: DsOtpInput.digits(
            length: 4,
            value: value,
            autofocus: true,
            isLoading: isLoading,
            onChanged: onChanged ?? (_) {},
          ),
        ),
      ),
    );

void main() {
  testWidgets('the keyboard stays up while the code is checked', (tester) async {
    await tester.pumpWidget(_host('', isLoading: false));
    await tester.pump();

    expect(tester.testTextInput.isVisible, isTrue);

    await tester.pumpWidget(_host('1234', isLoading: true));
    await tester.pump();

    expect(
      tester.testTextInput.isVisible,
      isTrue,
      reason: 'a rejected code must be correctable without tapping the field again',
    );
  });

  testWidgets('completing the code does not dismiss the keyboard', (tester) async {
    final completed = <String>[];

    await tester.pumpWidget(
      MaterialApp(
        theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
        home: Scaffold(
          body: Center(
            child: DsOtpInput.digits(
              length: 4,
              value: '',
              autofocus: true,
              isLoading: false,
              onChanged: (_) {},
              onCompleted: completed.add,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.enterText(find.byType(TextField), '1234');
    await tester.pump();

    expect(completed, ['1234']);
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('the digits are frozen while the code is checked', (tester) async {
    final changes = <String>[];

    await tester.pumpWidget(_host('1234', isLoading: true, onChanged: changes.add));
    await tester.pump();

    await tester.enterText(find.byType(TextField), '12345');
    await tester.pump();

    expect(changes, isEmpty, reason: 'input is locked during validation');
  });

  testWidgets('the field accepts input again once the check is over', (tester) async {
    final changes = <String>[];

    await tester.pumpWidget(_host('', isLoading: false, onChanged: changes.add));
    await tester.pump();

    await tester.enterText(find.byType(TextField), '12');
    await tester.pump();

    expect(changes, ['12']);
  });
}
