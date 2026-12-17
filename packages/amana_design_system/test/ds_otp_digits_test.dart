import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(DsBackdropPerformance.resetForTest);

  testWidgets('OTP field converts Arabic digits and drops separators', (t) async {
    var value = '';
    await t.pumpWidget(
      MaterialApp(
        theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
        home: Material(
          child: StatefulBuilder(
            builder: (c, set) =>
                DsOtpInput.digits(value: value, onChanged: (v) => set(() => value = v)),
          ),
        ),
      ),
    );
    await t.enterText(find.byType(TextField), '١٢٣ ٤٥٦');
    await t.pump();
    expect(value, '123456');
  });
}
