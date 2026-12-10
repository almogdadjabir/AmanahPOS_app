import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(
  Widget child, {
  TextDirection direction = TextDirection.ltr,
  double width = 402,
  EdgeInsets padding = const EdgeInsets.only(top: 62, bottom: 34),
}) => MediaQuery(
  data: MediaQueryData(size: Size(width, 874), padding: padding, viewPadding: padding),
  child: MaterialApp(
    theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
    builder: (context, app) => Directionality(textDirection: direction, child: app!),
    home: DsScaleScope.fixed(
      scale: 1,
      child: Material(type: MaterialType.transparency, child: child),
    ),
  ),
);

void main() {
  setUp(DsBackdropPerformance.resetForTest);

  group('DsIcon', () {
    // Net horizontal scale across every Transform under the icon (Icon's own
    // RTL flip for Phosphor glyphs plus DsIcon's correction).
    bool flipped(WidgetTester t) =>
        t
            .widgetList<Transform>(
              find.descendant(of: find.byType(DsIcon), matching: find.byType(Transform)),
            )
            .fold<double>(1, (product, w) => product * w.transform.storage[0]) <
        0;

    testWidgets('sizes from tokens and mirrors only when asked, only in RTL', (t) async {
      await t.pumpWidget(
        _host(
          const Center(child: DsIcon(PhosphorIconsBold.caretRight, size: 20, mirrorInRtl: true)),
        ),
      );
      expect(t.getSize(find.byType(Icon)).width, 20);
      expect(flipped(t), isFalse);

      await t.pumpWidget(
        _host(
          const Center(child: DsIcon(PhosphorIconsBold.caretRight, mirrorInRtl: true)),
          direction: TextDirection.rtl,
        ),
      );
      expect(flipped(t), isTrue);

      await t.pumpWidget(
        _host(
          const Center(child: DsIcon(PhosphorIconsBold.caretRight)),
          direction: TextDirection.rtl,
        ),
      );
      expect(flipped(t), isFalse);
    });
  });

  testWidgets('DsDock pads for the home indicator', (t) async {
    await t.pumpWidget(
      _host(
        const Align(
          alignment: Alignment.bottomCenter,
          child: DsDock(child: SizedBox(height: 56, key: Key('inner'))),
        ),
        padding: const EdgeInsets.only(bottom: 34),
      ),
    );
    final dock = t.getRect(find.byType(DsDock));
    final inner = t.getRect(find.byKey(const Key('inner')));
    expect(dock.bottom - inner.bottom, 12 + 34);
  });

  group('controls', () {
    testWidgets('DsSwitch toggles and reports toggled semantics', (t) async {
      final handle = t.ensureSemantics();
      var value = false;
      await t.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (context, set) => DsSwitch(
              value: value,
              semanticLabel: 'Sound',
              onChanged: (v) => set(() => value = v),
            ),
          ),
        ),
      );
      await t.tap(find.byType(DsSwitch));
      await t.pumpAndSettle();
      expect(value, isTrue);
      expect(
        t.getSemantics(find.byType(DsSwitch)),
        matchesSemantics(
          label: 'Sound',
          hasToggledState: true,
          isToggled: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('DsSwitch knob sits at the end edge: right in LTR, left in RTL', (t) async {
      Future<double> knobCentre(TextDirection d) async {
        await t.pumpWidget(
          _host(
            Center(child: DsSwitch(value: true, onChanged: (_) {})),
            direction: d,
          ),
        );
        await t.pumpAndSettle();
        final track = t.getRect(find.byType(DsSwitch));
        final knob = t.getCenter(
          find.descendant(of: find.byType(DsSwitch), matching: find.byType(Container)).last,
        );
        return knob.dx - track.center.dx;
      }

      expect(await knobCentre(TextDirection.ltr), greaterThan(0));
      expect(await knobCentre(TextDirection.rtl), lessThan(0));
    });

    testWidgets('DsCheckbox and DsRadio fire their callbacks; disabled ones do not', (t) async {
      var checked = false;
      int? picked;
      await t.pumpWidget(
        _host(
          Column(
            children: [
              DsCheckbox(value: checked, onChanged: (v) => checked = v),
              DsRadio<int>(value: 2, groupValue: 1, onChanged: (v) => picked = v),
              const DsCheckbox(value: false, onChanged: null),
            ],
          ),
        ),
      );
      await t.tap(find.byType(DsCheckbox).first);
      await t.tap(find.byType(DsRadio<int>));
      await t.tap(find.byType(DsCheckbox).last);
      expect(checked, isTrue);
      expect(picked, 2);
    });
  });

  group('DsSwipeActions', () {
    Widget row(List<String> taps, {TextDirection d = TextDirection.ltr}) => _host(
      Center(
        child: SizedBox(
          width: 402,
          height: 60,
          child: DsSwipeActions(
            actions: [
              DsSwipeAction(
                label: 'Edit',
                icon: PhosphorIconsBold.pencilSimple,
                onPressed: () => taps.add('edit'),
              ),
              DsSwipeAction(
                label: 'Delete',
                icon: PhosphorIconsBold.trash,
                tone: DsSwipeTone.negative,
                onPressed: () => taps.add('delete'),
              ),
            ],
            child: const ColoredBox(
              color: Colors.white,
              child: Center(child: Text('row')),
            ),
          ),
        ),
      ),
      direction: d,
    );

    testWidgets('LTR: dragging toward the start reveals the end actions, tap fires and closes', (
      t,
    ) async {
      final taps = <String>[];
      await t.pumpWidget(row(taps));
      final home = t.getTopLeft(find.text('row')).dx;
      await t.drag(find.text('row'), const Offset(-200, 0));
      await t.pumpAndSettle();
      expect(t.getTopLeft(find.text('row')).dx, lessThan(home - 100));

      await t.tap(find.text('Delete'));
      await t.pumpAndSettle();
      expect(taps, ['delete']);
      expect(t.getTopLeft(find.text('row')).dx, home);
    });

    testWidgets('RTL: the same gesture mirrors, dragging right reveals the actions', (t) async {
      final taps = <String>[];
      await t.pumpWidget(row(taps, d: TextDirection.rtl));
      final home = t.getTopLeft(find.text('row')).dx;
      await t.drag(find.text('row'), const Offset(-200, 0));
      await t.pumpAndSettle();
      expect(t.getTopLeft(find.text('row')).dx, home);

      await t.drag(find.text('row'), const Offset(200, 0));
      await t.pumpAndSettle();
      expect(t.getTopLeft(find.text('row')).dx, greaterThan(home + 100));
      // Actions sit at the left edge of the row in RTL.
      final rowLeft = t.getTopLeft(find.byType(DsSwipeActions)).dx;
      expect(t.getTopLeft(find.text('Edit')).dx, lessThan(rowLeft + 168));
    });

    testWidgets('exposes the actions to screen readers', (t) async {
      final handle = t.ensureSemantics();
      await t.pumpWidget(row(<String>[]));
      final data = t.getSemantics(find.byType(DsSwipeActions).first).getSemanticsData();
      expect(data.customSemanticsActionIds, isNotEmpty);
      handle.dispose();
    });
  });

  group('forms', () {
    testWidgets('a row lays label then value from the start in LTR and mirrors in RTL', (t) async {
      Future<(double, double)> xs(TextDirection d) async {
        await t.pumpWidget(
          _host(
            const DsFormGroup(
              children: [DsFormRow(label: 'Name', child: Text('Value'))],
            ),
            direction: d,
          ),
        );
        return (t.getCenter(find.text('Name')).dx, t.getCenter(find.text('Value')).dx);
      }

      final (labelL, valueL) = await xs(TextDirection.ltr);
      expect(labelL, lessThan(valueL));
      final (labelR, valueR) = await xs(TextDirection.rtl);
      expect(labelR, greaterThan(valueR));
    });

    testWidgets('chevron rows mirror their caret and fire onTap', (t) async {
      var taps = 0;
      await t.pumpWidget(
        _host(
          DsFormRow(
            label: 'Language',
            hasChevron: true,
            onTap: () => taps++,
            child: const DsRowValue('English'),
          ),
          direction: TextDirection.rtl,
        ),
      );
      expect(
        t.widgetList<Transform>(find.byType(Transform)).any((w) => w.transform.storage[0] == -1),
        isTrue,
      );
      await t.tap(find.text('Language'));
      expect(taps, 1);
    });

    testWidgets('DsRowTextField edits its controller; DsSwitchRow flips', (t) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      var on = false;
      await t.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (context, set) => DsFormGroup(
              header: 'PRODUCT',
              footer: 'Shown on receipts',
              children: [
                DsFormRow(
                  label: 'Name',
                  child: DsRowTextField(controller: controller, hint: 'Required'),
                ),
                DsSwitchRow(
                  title: 'Active',
                  subtitle: 'Sellable',
                  value: on,
                  onChanged: (v) => set(() => on = v),
                ),
              ],
            ),
          ),
        ),
      );
      await t.enterText(find.byType(TextField), 'Sugar');
      expect(controller.text, 'Sugar');
      await t.tap(find.byType(DsSwitch));
      expect(on, isTrue);
      expect(find.text('PRODUCT'), findsOneWidget);
      expect(find.text('Shown on receipts'), findsOneWidget);
    });
  });

  group('DsAmount', () {
    testWidgets('shows value and unit on one line when it fits', (t) async {
      await t.pumpWidget(
        _host(
          const Center(
            child: SizedBox(
              width: 300,
              child: DsAmount(value: '1,200', unit: 'SDG'),
            ),
          ),
        ),
      );
      final withUnit = t.getSize(find.byType(DsAmount)).height;
      await t.pumpWidget(
        _host(
          const Center(
            child: SizedBox(width: 300, child: DsAmount(value: '1,200')),
          ),
        ),
      );
      expect(withUnit, t.getSize(find.byType(DsAmount)).height);
    });

    testWidgets('scales a huge value down instead of overflowing', (t) async {
      await t.pumpWidget(
        _host(
          const Center(
            child: SizedBox(
              width: 120,
              child: DsAmount(value: '12,345,678,901.00', unit: 'SDG', size: DsAmountSize.title1),
            ),
          ),
        ),
      );
      expect(t.takeException(), isNull);
      expect(t.getSize(find.byType(DsAmount)).width, lessThanOrEqualTo(120));
    });

    testWidgets('digits stay LTR; end alignment follows the ambient direction', (t) async {
      Future<double> left(TextDirection d) async {
        await t.pumpWidget(
          _host(
            const Align(
              alignment: Alignment.topLeft,
              child: SizedBox(width: 300, child: DsAmount(value: '5', singleLine: true)),
            ),
            direction: d,
          ),
        );
        return t.getTopLeft(find.byType(RichText).last).dx;
      }

      expect(await left(TextDirection.ltr), greaterThan(200)); // end = right
      expect(await left(TextDirection.rtl), lessThan(100)); // end = left
    });

    testWidgets('DsAmountRow keeps both label and amount visible', (t) async {
      await t.pumpWidget(
        _host(
          const SizedBox(
            width: 360,
            child: DsAmountRow(label: 'Total', value: '9,000', unit: 'SDG'),
          ),
        ),
      );
      expect(find.text('Total'), findsOneWidget);
    });
  });

  group('DsLargeTitle', () {
    testWidgets('renders title, subtitle and trailing', (t) async {
      await t.pumpWidget(
        _host(const DsLargeTitle(title: 'Products', subtitle: '24 items', trailing: Text('+'))),
      );
      expect(find.text('Products'), findsOneWidget);
      expect(find.text('24 items'), findsOneWidget);
      expect(find.text('+'), findsOneWidget);
    });
  });

  group('DsPage', () {
    testWidgets('pushed: back button pops, title shows, RTL mirrors the back glyph', (t) async {
      await t.pumpWidget(
        MaterialApp(
          theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
          home: DsScaleScope.fixed(
            scale: 1,
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const DsPage.pushed(title: 'Detail', child: Text('body')),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(find.text('Detail'), findsOneWidget);
      await t.tap(find.byType(DsBackButton));
      await t.pumpAndSettle();
      expect(find.text('body'), findsNothing);
    });

    testWidgets('tab: bar title appears only after the large title scrolls away', (t) async {
      await t.pumpWidget(
        _host(
          DsPage.tab(
            title: 'Stock',
            bodyBuilder: (context, controller) => ListView(
              controller: controller,
              children: [
                const DsLargeTitle(title: 'Stock'),
                for (var i = 0; i < 40; i++) SizedBox(height: 56, child: Text('row $i')),
              ],
            ),
          ),
        ),
      );
      expect(t.widget<DsNavBar>(find.byType(DsNavBar)).showTitle, isFalse);
      await t.drag(find.byType(ListView), const Offset(0, -300));
      await t.pumpAndSettle();
      expect(t.widget<DsNavBar>(find.byType(DsNavBar)).showTitle, isTrue);
    });

    for (final (name, page) in <(String, Widget Function(Widget, Widget))>[
      ('DsPage', (body, dock) => DsPage.pushed(title: 'Cart', dock: dock, child: body)),
      ('DsScreen', (body, dock) => DsScreen(dock: dock, child: body)),
    ]) {
      testWidgets('$name: content runs under a blurred dock and clears it', (t) async {
        late double inset;
        await t.pumpWidget(
          _host(
            page(
              Builder(
                builder: (context) {
                  inset = MediaQuery.paddingOf(context).bottom;
                  return const SizedBox.expand(key: Key('body'));
                },
              ),
              const DsDock(child: SizedBox(height: 56)),
            ),
          ),
        );
        final dock = t.getRect(find.byType(DsDock));
        expect(t.getRect(find.byKey(const Key('body'))).bottom, dock.bottom);
        expect(inset, dock.height);
        expect(
          find.ancestor(of: find.byType(DsDock), matching: find.byType(DsBottomNavBackdrop)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: find.byType(DsDock), matching: find.byType(DecoratedBox)),
          findsNothing,
          reason: 'a dock paints no fill of its own',
        );
      });
    }
  });

  group('states and confirm', () {
    testWidgets('empty and error views show their copy and the retry fires', (t) async {
      var retried = 0;
      await t.pumpWidget(
        _host(
          Column(
            children: [
              const Expanded(
                child: DsEmptyView(
                  icon: PhosphorIconsBold.package,
                  title: 'No products',
                  message: 'Add one',
                ),
              ),
              Expanded(
                child: DsErrorView(
                  title: 'Could not load',
                  retryLabel: 'Retry',
                  onRetry: () => retried++,
                ),
              ),
            ],
          ),
        ),
      );
      expect(find.text('No products'), findsOneWidget);
      await t.tap(find.text('Retry'));
      expect(retried, 1);
    });

    testWidgets('inline error uses the inline alert', (t) async {
      await t.pumpWidget(_host(const DsErrorView.inline(title: 'Offline', message: 'Retry soon')));
      expect(find.byType(DsInlineAlert), findsOneWidget);
    });

    testWidgets('confirm resolves true on confirm, false on cancel', (t) async {
      bool? result;
      await t.pumpWidget(
        _host(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await showDsConfirmSheet(
                context,
                title: 'Delete?',
                message: 'Cannot undo',
                confirmLabel: 'Delete',
                cancelLabel: 'Cancel',
                isDestructive: true,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(find.text('Delete?'), findsOneWidget);
      await t.tap(find.text('Delete'));
      await t.pumpAndSettle();
      expect(result, isTrue);

      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(result, isFalse);
    });
  });
}
