// The pill is sized by its slots, and the loader is centred inside that same
// box, so a PIN going off to be checked must not move or resize the field.
import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(
  theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
  home: DsScaleScope.fixed(
    scale: 1,
    child: Scaffold(body: Center(child: child)),
  ),
);

Size _fieldSize(WidgetTester tester) => tester.getSize(find.byType(DsPinField));

void main() {
  testWidgets('the pill hugs its slots rather than the screen', (tester) async {
    await tester.pumpWidget(_host(const DsPinField(value: '')));

    // Figma 4982:122201: four 38pt slots, 8pt apart, in 24pt of padding.
    expect(_fieldSize(tester).width, 4 * 38 + 3 * 8 + 2 * 24);
  });

  testWidgets('swapping in the loader leaves the pill the same size', (tester) async {
    await tester.pumpWidget(_host(const DsPinField(value: '1234')));
    final resting = _fieldSize(tester);

    await tester.pumpWidget(_host(const DsPinField(value: '1234', isLoading: true)));
    await tester.pump(const Duration(milliseconds: 400));

    expect(_fieldSize(tester), resting);
    expect(find.byType(DsDotLoader), findsOneWidget);
  });

  testWidgets('the slots track how much of the PIN is entered', (tester) async {
    await tester.pumpWidget(_host(const DsPinField(value: '12')));

    final colors = DsColors.light;
    final slots = tester.widgetList<DsText>(find.byType(DsText)).toList();

    expect(slots, hasLength(4));
    expect(slots[0].color, colors.globalForegroundPrimary);
    expect(slots[1].color, colors.globalForegroundPrimary);
    expect(slots[2].color, colors.globalForegroundDisabled);
    expect(slots[3].color, colors.globalForegroundDisabled);
  });

  testWidgets('a rejected PIN reddens its slots and reports itself', (tester) async {
    await tester.pumpWidget(_host(const DsPinField(value: '1234')));
    await tester.pumpWidget(_host(const DsPinField(value: '1234', errorText: 'Do not match')));
    await tester.pump();

    expect(find.text('Do not match'), findsOneWidget);

    final slots = tester.widgetList<DsText>(find.byType(DsText)).take(4);
    for (final slot in slots) {
      expect(slot.color, DsColors.light.systemNegativeForegroundSecondary);
    }
  });

  testWidgets('a rejected PIN asks to be cleared once the error has been read', (tester) async {
    var settled = 0;

    await tester.pumpWidget(_host(const DsPinField(value: '1234')));
    await tester.pumpWidget(
      _host(DsPinField(value: '1234', errorText: 'Do not match', onErrorSettled: () => settled++)),
    );

    await tester.pump(DsPinField.errorHold - const Duration(milliseconds: 50));
    expect(settled, 0, reason: 'the rejection has to stay up long enough to read');

    await tester.pump(const Duration(milliseconds: 100));
    expect(settled, 1, reason: 'PIN slots carry nothing to correct, so they clear themselves');

    await tester.pump(const Duration(seconds: 1));
    expect(settled, 1, reason: 'and it only asks once');
  });

  testWidgets('clearing the error stops the pending hold', (tester) async {
    var settled = 0;

    await tester.pumpWidget(_host(const DsPinField(value: '1234')));
    await tester.pumpWidget(
      _host(DsPinField(value: '1234', errorText: 'Do not match', onErrorSettled: () => settled++)),
    );
    await tester.pump(const Duration(milliseconds: 200));

    await tester.pumpWidget(_host(DsPinField(value: '', onErrorSettled: () => settled++)));
    await tester.pump(const Duration(seconds: 2));

    expect(settled, 0);
  });
}
