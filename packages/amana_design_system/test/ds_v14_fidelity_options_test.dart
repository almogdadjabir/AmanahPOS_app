import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host(Widget child) => MaterialApp(
  theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
  home: DsScaleScope.fixed(
    scale: 1,
    child: Scaffold(body: Center(child: child)),
  ),
);

Color? fillOf(WidgetTester t, Finder f) =>
    ((t.widget<Container>(
              find.descendant(of: f, matching: find.byType(Container)).first,
            )).decoration
            as ShapeDecoration?)
        ?.color;

void main() {
  testWidgets('primary isGreyWhenDisabled: solid disabled fill, full-opacity white label', (
    t,
  ) async {
    await t.pumpWidget(
      host(
        const Column(
          children: [
            DsButton.primary(
              key: ValueKey('grey'),
              onPressed: null,
              label: 'g',
              isGreyWhenDisabled: true,
            ),
            DsButton.primary(key: ValueKey('plain'), onPressed: null, label: 'p'),
          ],
        ),
      ),
    );
    final ds = t.element(find.byKey(const ValueKey('grey'))).ds;
    expect(fillOf(t, find.byKey(const ValueKey('grey'))), ds.color.globalForegroundDisabled);
    expect(fillOf(t, find.byKey(const ValueKey('plain'))), ds.brand.brandBackgroundPrimary);
    final greyOpacity = t.widget<Opacity>(
      find.descendant(of: find.byKey(const ValueKey('grey')), matching: find.byType(Opacity)),
    );
    expect(greyOpacity.opacity, 1);
  });

  testWidgets('subtle status badge: v14 pale chips, 28 high', (t) async {
    await t.pumpWidget(
      host(
        const Column(
          children: [
            DsStatusBadge.approved('ok', hasIcon: false, isSubtle: true),
            DsStatusBadge.rejected('no', hasIcon: false, isSubtle: true),
          ],
        ),
      ),
    );
    final ds = t.element(find.text('ok')).ds;
    final ok = find.byType(DsStatusBadge).at(0), no = find.byType(DsStatusBadge).at(1);
    expect(t.getSize(ok).height, 28);
    expect(fillOf(t, ok), ds.brand.brandBackgroundSecondary);
    expect(fillOf(t, no), ds.color.systemNegativeBackgroundSecondary);
    expect(t.widget<Text>(find.text('ok')).style?.color, ds.brand.brandForegroundSecondary);
    expect(t.widget<Text>(find.text('no')).style?.color, ds.color.systemNegativeForegroundPrimary);
  });

  testWidgets('overlay background and padBottom override the defaults', (t) async {
    await t.pumpWidget(
      host(
        const DsOverlay(
          title: 't',
          background: Color(0xFF123456),
          padBottom: 28,
          child: SizedBox(key: ValueKey('body'), height: 10),
        ),
      ),
    );
    final box = t.widget<DecoratedBox>(
      find.descendant(of: find.byType(DsOverlay), matching: find.byType(DecoratedBox)).first,
    );
    expect((box.decoration as ShapeDecoration).color, const Color(0xFF123456));
    final overlay = t.getRect(find.byType(DsOverlay));
    expect(overlay.bottom - t.getRect(find.byKey(const ValueKey('body'))).bottom, 28);
  });

  testWidgets('a default overlay keeps its fixed 44 header on a scaled screen', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
        home: DsScaleScope.fixed(
          scale: 1.2,
          child: const Scaffold(
            body: DsOverlay(title: 't', child: SizedBox(height: 10)),
          ),
        ),
      ),
    );
    final header = t
        .widgetList<ConstrainedBox>(
          find.descendant(of: find.byType(DsOverlay), matching: find.byType(ConstrainedBox)),
        )
        .where((b) => b.constraints.minHeight > 0);
    expect(header.map((b) => b.constraints.minHeight), contains(44));
  });

  testWidgets('hideTitle keeps the name for screen readers; gap spaces head and body', (t) async {
    final semantics = t.ensureSemantics();
    await t.pumpWidget(
      host(
        const SizedBox(
          width: 402,
          child: DsOverlay(
            title: 'ANNA K',
            hideTitle: true,
            gap: 12,
            trailing: SizedBox(key: ValueKey('close'), width: 44, height: 44),
            child: SizedBox(key: ValueKey('body'), height: 10),
          ),
        ),
      ),
    );
    expect(find.text('ANNA K'), findsNothing);
    expect(find.bySemanticsLabel('ANNA K'), findsOneWidget);
    final close = t.getRect(find.byKey(const ValueKey('close')));
    expect(t.getRect(find.byType(DsOverlay)).right - close.right, 16);
    expect(t.getRect(find.byKey(const ValueKey('body'))).top - close.bottom, 12);
    semantics.dispose();
  });

  testWidgets('isTight drops the horizontal padding so icon + label fit a narrow cell', (t) async {
    await t.pumpWidget(
      host(
        SizedBox(
          width: 100,
          child: DsButton.neutral(onPressed: () {}, icon: Icons.star, label: 'Save', isTight: true),
        ),
      ),
    );
    final label = t.getRect(find.text('Save'));
    expect(label.width, greaterThan(30));
    expect(find.text('Save').evaluate().single.renderObject!.paintBounds.isEmpty, isFalse);
  });
}
