import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child, {bool rtl = false, double scale = 1}) => MaterialApp(
  theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
  home: Directionality(
    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
    child: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(scale)),
      child: DsScaleScope(child: Scaffold(body: child)),
    ),
  ),
);

void main() {
  testWidgets('rows read as "label: value"; RTL and 200% text do not overflow', (tester) async {
    for (final rtl in [false, true]) {
      await tester.pumpWidget(
        _host(
          rtl: rtl,
          scale: 2,
          const SizedBox(
            width: 320,
            child: DsDeltaSummary(
              rows: [
                DsDeltaRow('Recorded stock', '-85'),
                DsDeltaRow('Physical count', '0'),
                DsDeltaRow('Difference', '+85', tone: DsDeltaTone.positive),
                DsDeltaRow('New stock', '0', emphasis: true),
              ],
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel('Difference: +85'), findsOneWidget);
    }
  });
}
