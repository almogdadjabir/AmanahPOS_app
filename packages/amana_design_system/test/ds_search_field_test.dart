import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(
  theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
  home: DsScaleScope(child: Scaffold(body: child)),
);

void main() {
  testWidgets('forwards keyboardType, inputFormatters and enabled', (tester) async {
    await tester.pumpWidget(
      _host(
        DsSearchField(
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          enabled: false,
        ),
      ),
    );
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.keyboardType, TextInputType.number);
    expect(field.inputFormatters, hasLength(1));
    expect(field.enabled, isFalse);
  });

  testWidgets('defaults are unchanged', (tester) async {
    await tester.pumpWidget(_host(const DsSearchField()));
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.keyboardType, isNot(TextInputType.number));
    expect(field.inputFormatters, isNull);
    expect(field.enabled, isTrue);
  });

  testWidgets('clear button hidden while disabled', (tester) async {
    final c = TextEditingController(text: 'abc');
    await tester.pumpWidget(_host(DsSearchField(controller: c, enabled: false)));
    expect(find.byIcon(PhosphorIconsFill.xCircle), findsNothing);
  });

  testWidgets('trigger has no text input and never takes focus', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(DsSearchField.trigger(placeholder: 'Search', onTap: () => taps++)),
    );

    expect(find.byType(EditableText), findsNothing);
    expect(find.text('Search'), findsOneWidget);

    await tester.tap(find.byType(DsSearchField));
    await tester.pump(const Duration(milliseconds: 200));

    expect(taps, 1);
    expect(tester.testTextInput.hasAnyClients, isFalse);
  });

  testWidgets('trigger matches the live field height', (tester) async {
    await tester.pumpWidget(
      _host(
        Column(
          children: [
            DsSearchField.trigger(placeholder: 'Search', onTap: () {}),
            const DsSearchField(placeholder: 'Search'),
          ],
        ),
      ),
    );
    final heights = tester
        .renderObjectList<RenderBox>(find.byType(DsSearchField))
        .map((b) => b.size.height);
    expect(heights.toSet(), hasLength(1));
  });
}
