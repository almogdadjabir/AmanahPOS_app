import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a header keeps its gap and inset even when rows touch', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
        home: const Scaffold(
          body: DsList(
            header: DsListHeader(title: 'Manage'),
            hasBackground: true,
            spacing: DsSpace.zero,
            children: [SizedBox(key: ValueKey('row'), height: 40)],
          ),
        ),
      ),
    );
    final header = tester.getRect(find.text('Manage'));
    final row = tester.getRect(find.byKey(const ValueKey('row')));
    expect(row.top - header.bottom, greaterThanOrEqualTo(6));
    expect(header.left, greaterThan(row.left));
  });
}
