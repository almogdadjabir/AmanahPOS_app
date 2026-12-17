import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child, {double width = 360}) => MediaQuery(
  data: MediaQueryData(size: Size(width, 800)),
  child: MaterialApp(
    theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
    builder: (c, app) => Directionality(textDirection: TextDirection.ltr, child: app!),
    home: Scaffold(body: Align(alignment: Alignment.bottomCenter, child: child)),
  ),
);

void main() {
  setUp(DsBackdropPerformance.resetForTest);

  testWidgets('actions sit on the blur, rows run under them, dock height is the content padding', (t) async {
    double? padding;
    await t.pumpWidget(_host(
      ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 500),
        child: DsOverlay(
          title: 'Cart',
          blurActions: true,
          actions: [DsButton.primary(label: 'Pay', onPressed: () {})],
          child: Builder(builder: (context) {
            padding = MediaQuery.paddingOf(context).bottom;
            return ListView.builder(
              padding: EdgeInsets.only(bottom: padding!),
              itemCount: 40,
              itemBuilder: (_, i) => SizedBox(height: 56, child: Text('row $i', key: ValueKey('row$i'))),
            );
          }),
        ),
      ),
    ));
    await t.pump();
    await t.pump();

    expect(find.descendant(of: find.byType(DsOverlay), matching: find.byType(BackdropFilter)), findsWidgets);

    final dock = t.getRect(find.byType(DsButton));
    final list = t.getRect(find.byType(ListView));
    // The list's viewport reaches the bottom of the sheet: it runs under the dock.
    expect(list.bottom, greaterThanOrEqualTo(dock.bottom));
    expect(list.top, lessThan(dock.top));
    // The content knows how tall the dock is, so its last row can clear it.
    expect(padding, greaterThanOrEqualTo(dock.height));
    // The button is still tappable.
    var tapped = false;
    await t.pumpWidget(_host(
      ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 500),
        child: DsOverlay(
          title: 'Cart',
          blurActions: true,
          actions: [DsButton.primary(label: 'Pay', onPressed: () => tapped = true)],
          child: ListView(children: const [SizedBox(height: 900)]),
        ),
      ),
    ));
    await t.pump();
    await t.tap(find.text('Pay'));
    expect(tapped, isTrue);
  });
}
