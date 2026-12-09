// The package ships English defaults. Everything a primitive draws or speaks
// has to follow the host's translations, so the host can serve every locale
// without a word of them living in here.
import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget wrap(Widget child, {DsStrings? strings}) => MaterialApp(
  theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
  home: Scaffold(
    body: strings == null ? child : DsStringsScope(strings: strings, child: child),
  ),
);

class _Probe extends StatelessWidget {
  const _Probe();
  @override
  Widget build(BuildContext context) {
    final s = context.ds.strings;
    return Text('${s.close}|${DsStrings.fill(s.pageOf, [1, 3])}');
  }
}

void main() {
  testWidgets('without a scope the primitives fall back to English', (tester) async {
    await tester.pumpWidget(wrap(const _Probe()));
    expect(find.text('Close|Page 1 of 3'), findsOneWidget);
  });

  testWidgets('the host scope replaces every string', (tester) async {
    await tester.pumpWidget(
      wrap(
        const _Probe(),
        strings: const DsStrings(close: 'Yopish', pageOf: '{} / {}'),
      ),
    );
    expect(find.text('Yopish|1 / 3'), findsOneWidget);
  });

  testWidgets('the Arabic preset can be injected', (tester) async {
    await tester.pumpWidget(wrap(const _Probe(), strings: DsStrings.arabic));
    expect(find.text('إغلاق|الصفحة 1 من 3'), findsOneWidget);
  });

  testWidgets('a locale switch rebuilds the primitives under the scope', (tester) async {
    await tester.pumpWidget(wrap(const _Probe(), strings: const DsStrings()));
    expect(find.text('Close|Page 1 of 3'), findsOneWidget);
    await tester.pumpWidget(wrap(const _Probe(), strings: DsStrings.arabic));
    await tester.pump();
    expect(find.text('Close|Page 1 of 3'), findsNothing);
  });
}
