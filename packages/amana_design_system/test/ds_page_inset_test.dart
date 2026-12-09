import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const double _statusBar = 40;

Widget _host(Widget child) => MaterialApp(
  theme: ThemeData(
    extensions: [DsTheme(mode: DsThemeMode.light, scale: DsTypeScale.regular)],
  ),
  home: MediaQuery(
    data: const MediaQueryData(padding: EdgeInsets.only(top: _statusBar)),
    child: DsScaleScope.fixed(scale: 1, child: child),
  ),
);

const double _bar = _statusBar + DsNavBar.toolbarHeight + 8;

void main() {
  for (final docked in [false, true]) {
    testWidgets('content reads the bar height as its top inset (dock: $docked)', (t) async {
      late double top;
      await t.pumpWidget(
        _host(
          DsPage.pushed(
            title: 'Update stock',
            dock: docked ? const DsDock(child: SizedBox(height: 20)) : null,
            child: Builder(
              builder: (context) {
                top = MediaQuery.paddingOf(context).top;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      );

      expect(top, _bar);
    });
  }

  testWidgets('contentTop is the bar height from above or inside the page', (t) async {
    late double above;
    late double inside;
    await t.pumpWidget(
      _host(
        Builder(
          builder: (context) {
            above = DsPage.contentTop(context);
            return DsPage.pushed(
              title: 'Edit product',
              child: Builder(
                builder: (context) {
                  inside = DsPage.contentTop(context);
                  return const SizedBox.expand();
                },
              ),
            );
          },
        ),
      ),
    );

    expect(above, _bar);
    expect(inside, _bar);
  });

  testWidgets('contentTop in the tab shell does not add a second bar', (t) async {
    late double top;
    await t.pumpWidget(
      _host(
        DsShell(
          navBar: const DsNavBar(title: 'Shop'),
          body: Builder(
            builder: (context) {
              top = DsPage.contentTop(context);
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );

    expect(top, _bar);
  });
}
