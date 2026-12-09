import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(
  theme: ThemeData(
    extensions: [DsTheme(mode: DsThemeMode.light, scale: DsTypeScale.regular)],
  ),
  // `home` without a Scaffold: nothing above the child is a Material.
  home: DsScaleScope.fixed(scale: 1, child: child),
);

void main() {
  testWidgets('a spinner with no sized parent stays small', (t) async {
    await t.pumpWidget(_host(const Center(child: DsSpinner())));

    expect(t.getSize(find.byType(DsSpinner)), const Size.square(24));
  });

  testWidgets('a banner outside any Material has no underlined text', (t) async {
    await t.pumpWidget(
      _host(
        const Align(
          alignment: Alignment.topCenter,
          child: DsNotification.notification(message: 'Saved', tone: DsAlertTone.positive),
        ),
      ),
    );

    final style = DefaultTextStyle.of(t.element(find.text('Saved'))).style;
    expect(style.decoration, isNot(TextDecoration.underline));
  });

  testWidgets('a tab inside the shell keeps its action and drops its title', (t) async {
    await t.pumpWidget(
      _host(
        DsShell(
          navBar: const DsNavBar(title: 'Shop'),
          body: DsPage.tab(
            title: 'Products',
            trailing: const Text('Add'),
            bodyBuilder: (context, _) => Column(
              children: [
                SizedBox(height: MediaQuery.paddingOf(context).top),
                const DsLargeTitle(title: 'Products'),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('Add'), findsOneWidget);
    expect(find.text('Products'), findsNothing);
    // One bar's height above the content, not two.
    expect(t.getTopLeft(find.byType(DsLargeTitle)).dy, lessThan(60));
  });
}
