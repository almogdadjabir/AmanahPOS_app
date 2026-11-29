import 'package:amana_pos/theme/app_theme.dart';
import 'package:amana_pos/theme/phosphor_icons.dart';
import 'package:amana_pos/widgets/app_group.dart';
import 'package:amana_pos/widgets/app_sheet_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host(Widget child, {TextDirection dir = TextDirection.ltr}) =>
    MaterialApp(
      theme: AppTheme.light,
      home: Directionality(
        textDirection: dir,
        child: Scaffold(body: child),
      ),
    );

void main() {
  group('AppSheetList', () {
    testWidgets('is borderless: no decorated box, no border', (t) async {
      await t.pumpWidget(
        host(
          const AppSheetList(
            children: [
              AppSheetRow(title: 'One'),
              AppSheetRow(title: 'Two'),
            ],
          ),
        ),
      );

      final list = find.byType(AppSheetList);
      final boxes = t.widgetList<DecoratedBox>(
        find.descendant(of: list, matching: find.byType(DecoratedBox)),
      );
      for (final box in boxes) {
        final d = box.decoration;
        // Only the hairline dividers (bottom-only border) may draw a line;
        // there must be no outline box and no rounded card.
        final border = d is BoxDecoration ? d.border : null;
        expect(border == null || !(border as Border).isUniform, isTrue);
        expect(d is BoxDecoration && d.borderRadius == null, isTrue);
      }
      expect(
        find.descendant(of: list, matching: find.byType(ClipRRect)),
        findsNothing,
      );
    });

    testWidgets('puts a divider only between rows', (t) async {
      await t.pumpWidget(
        host(
          const AppSheetList(
            children: [
              AppSheetRow(title: 'A'),
              AppSheetRow(title: 'B'),
              AppSheetRow(title: 'C'),
            ],
          ),
        ),
      );
      expect(find.byType(AppSheetDivider), findsNWidgets(2));
    });

    testWidgets('divider honours indent', (t) async {
      await t.pumpWidget(
        host(
          const AppSheetList(
            dividerIndent: AppSheetList.iconIndent,
            children: [
              AppSheetRow(title: 'A'),
              AppSheetRow(title: 'B'),
            ],
          ),
        ),
      );
      final divider = t.widget<Divider>(find.byType(Divider));
      expect(divider.indent, AppSheetList.iconIndent);
    });
  });

  group('AppSheetRow', () {
    testWidgets('shows a check only when selected', (t) async {
      await t.pumpWidget(
        host(
          const AppSheetList(
            children: [
              AppSheetRow(title: 'A', selected: true),
              AppSheetRow(title: 'B'),
            ],
          ),
        ),
      );
      expect(find.byIcon(PhosphorIconsRegular.check), findsOneWidget);
    });

    testWidgets('tap invokes the callback; null onTap is static', (t) async {
      var taps = 0;
      await t.pumpWidget(
        host(
          AppSheetList(
            children: [
              AppSheetRow(title: 'Tap me', onTap: () => taps++),
              const AppSheetRow(title: 'Static'),
            ],
          ),
        ),
      );
      await t.tap(find.text('Tap me'));
      await t.pump();
      expect(taps, 1);
      expect(
        find.ancestor(
          of: find.text('Static'),
          matching: find.byType(GestureDetector),
        ),
        findsNothing,
      );
    });

    testWidgets('renders subtitle, value, icon tile and trailing', (t) async {
      await t.pumpWidget(
        host(
          const AppSheetRow(
            title: 'Title',
            subtitle: 'Sub',
            value: '12.00',
            icon: PhosphorIconsRegular.storefront,
            trailing: Icon(Icons.star),
          ),
        ),
      );
      expect(find.text('Title'), findsOneWidget);
      expect(find.text('Sub'), findsOneWidget);
      expect(find.text('12.00'), findsOneWidget);
      expect(find.byType(AppIconTile), findsOneWidget);
      expect(find.byIcon(Icons.star), findsOneWidget);
    });

    testWidgets('custom leading wins over icon', (t) async {
      await t.pumpWidget(
        host(
          const AppSheetRow(
            title: 'T',
            icon: PhosphorIconsRegular.storefront,
            leading: Text('FLAG'),
          ),
        ),
      );
      expect(find.text('FLAG'), findsOneWidget);
      expect(find.byType(AppIconTile), findsNothing);
    });

    testWidgets('RTL: check sits at the left, leading at the right', (t) async {
      await t.pumpWidget(
        host(
          const AppSheetRow(
            title: 'Arabic',
            selected: true,
            leading: SizedBox(key: Key('lead'), width: 20, height: 20),
          ),
          dir: TextDirection.rtl,
        ),
      );
      final lead = t.getCenter(find.byKey(const Key('lead'))).dx;
      final check = t.getCenter(find.byIcon(PhosphorIconsRegular.check)).dx;
      expect(lead, greaterThan(check));
    });
  });
}
