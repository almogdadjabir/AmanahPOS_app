import 'package:amana_pos/theme/app_theme.dart';
import 'package:amana_pos/widgets/app_amount.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _big = '12,345,678.00';

Future<void> _pump(
  WidgetTester t,
  Widget child, {
  required double width,
  TextDirection dir = TextDirection.ltr,
}) {
  return t.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Directionality(
        textDirection: dir,
        child: Scaffold(
          body: Align(
            alignment: AlignmentDirectional.topStart,
            child: SizedBox(width: width, child: child),
          ),
        ),
      ),
    ),
  );
}

String _plain(WidgetTester t) => t
    .widgetList<RichText>(find.byType(RichText))
    .map((r) => r.text.toPlainText())
    .join('|');

bool _anyEllipsis(WidgetTester t) => t
    .widgetList<RichText>(find.byType(RichText))
    .any((r) => r.overflow == TextOverflow.ellipsis);

void main() {
  const style = TextStyle(fontSize: 22, fontWeight: FontWeight.w600);

  for (final dir in TextDirection.values) {
    group('AppAmount ($dir)', () {
      testWidgets('shows the whole value, never ellipsizes, in a tight slot', (
        t,
      ) async {
        await _pump(
          t,
          const AppAmount(value: _big, unit: 'SDG', style: style),
          width: 150,
          dir: dir,
        );
        expect(t.takeException(), isNull);
        expect(_plain(t), contains(_big));
        expect(_plain(t), contains('SDG'));
        expect(_anyEllipsis(t), isFalse);
      });

      testWidgets('scales down as a last resort when the value is wider '
          'than the slot', (t) async {
        await _pump(
          t,
          const AppAmount(value: _big, unit: 'SDG', style: style),
          width: 60,
          dir: dir,
        );
        expect(t.takeException(), isNull);
        expect(_plain(t), contains(_big));
        expect(_anyEllipsis(t), isFalse);
        expect(t.getSize(find.byType(AppAmount)).width, lessThanOrEqualTo(60));
      });
    });

    group('AppAmountRow ($dir)', () {
      testWidgets('long Arabic label and huge amount both stay readable', (
        t,
      ) async {
        const label = 'خصم على إجمالي المبيعات للعملاء المميزين والجملة';
        await _pump(
          t,
          const AppAmountRow(
            label: label,
            value: '−$_big',
            unit: 'SDG',
            amountStyle: style,
          ),
          width: 220,
          dir: dir,
        );
        expect(t.takeException(), isNull);
        expect(find.text(label), findsOneWidget);
        expect(_plain(t), contains(_big));
        expect(_anyEllipsis(t), isFalse);
      });
    });
  }

  for (final dir in [TextDirection.ltr, TextDirection.rtl]) {
    testWidgets('singleLine scales to fit, inside IntrinsicHeight ($dir)', (
      t,
    ) async {
      await _pump(
        t,
        IntrinsicHeight(
          child: Row(
            children: [
              Expanded(
                child: AppAmount(
                  value: _big,
                  unit: 'SDG',
                  singleLine: true,
                  textAlign: TextAlign.start,
                  style: style.copyWith(fontSize: 46),
                ),
              ),
            ],
          ),
        ),
        width: 120,
        dir: dir,
      );

      expect(t.takeException(), isNull);
      expect(_plain(t), contains(_big));
      expect(_plain(t), contains('SDG'));
      expect(_anyEllipsis(t), isFalse);
      expect(t.getSize(find.byType(AppAmount)).width, lessThanOrEqualTo(120));
    });
  }
}
