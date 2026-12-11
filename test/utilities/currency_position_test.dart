import 'package:amana_pos/features/receipt/domain/receipt_doc.dart';
import 'package:amana_pos/features/receipt/presentation/receipt_paper.dart';
import 'package:amana_pos/l10n/app_localizations_ar.dart';
import 'package:amana_pos/l10n/app_localizations_en.dart';
import 'package:amana_pos/utilities/currency_label.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

ReceiptDoc _doc() => ReceiptDoc(
  businessName: 'Shop',
  phone: '',
  currency: 'SDG',
  number: 'S-1',
  at: DateTime.utc(2026, 11, 26),
  status: 'completed',
  lines: const [],
  subtotal: 13,
  discount: 0,
  tax: 0,
  net: 13,
  paymentMethod: 'cash',
  isSynced: true,
);

Future<void> _pumpPaper(WidgetTester tester, {required bool arabic}) =>
    tester.pumpWidget(
      MaterialApp(
        home: SingleChildScrollView(
          child: Center(
            child: ReceiptPaper(
              doc: _doc(),
              settings: const ReceiptSettings(),
              l: arabic ? AppLocalizationsAr() : AppLocalizationsEn(),
              isRtl: arabic,
            ),
          ),
        ),
      ),
    );

double _x(WidgetTester tester, String unit, String part) {
  final p = tester.renderObject<RenderParagraph>(
    find.textContaining(unit, findRichText: true),
  );
  final start = p.text.toPlainText().indexOf(part);
  final box = p.getBoxesForSelection(
    TextSelection(baseOffset: start, extentOffset: start + part.length),
  );
  return box.first.left;
}

void main() {
  group('currencyLabel', () {
    test('SDG, or no code, reads in the app language', () {
      for (final code in ['SDG', '', null]) {
        expect(currencyLabel(AppLocalizationsAr(), code), 'ج.س');
        expect(currencyLabel(AppLocalizationsEn(), code), 'SDG');
      }
    });

    test('another currency keeps its code', () {
      expect(currencyLabel(AppLocalizationsAr(), 'USD'), 'USD');
    });
  });

  group('receipt total', () {
    testWidgets('English reads "13.00 SDG"', (tester) async {
      await _pumpPaper(tester, arabic: false);
      expect(find.text('13.00 SDG'), findsOneWidget);
    });

    testWidgets('Arabic uses ج.س, left of the number', (tester) async {
      await _pumpPaper(tester, arabic: true);
      expect(find.textContaining('SDG'), findsNothing);
      expect(
        _x(tester, 'ج.س', 'ج.س'),
        lessThan(_x(tester, 'ج.س', '13.00')),
      );
    });
  });
}
