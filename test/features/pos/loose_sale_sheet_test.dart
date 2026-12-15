import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/features/pos/domain/loose_sale_math.dart';
import 'package:amana_pos/features/pos/presentation/widgets/loose_sale_sheet.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

ProductData _milk({double stock = 48.2, String price = '3600.00'}) =>
    ProductData.fromJson({
      'id': 'milk',
      'name': 'Milk',
      'price': price,
      'unit': 'kg',
      'track_inventory': true,
      'stock_level': stock,
    });

Future<List<LooseSale>> _pump(
  WidgetTester tester,
  ProductData product, {
  Size size = const Size(420, 900),
}) async {
  final added = <LooseSale>[];
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
      home: Scaffold(
        body: LooseSalePanel(
          product: product,
          currency: 'SDG',
          onAdd: added.add,
          onClose: () {},
        ),
      ),
    ),
  );
  await tester.pump();
  return added;
}

Future<void> _type(WidgetTester tester, String digits) async {
  for (final d in digits.split('')) {
    await tester.tap(find.text(d).last);
    await tester.pump();
  }
}

void main() {
  for (final size in const [Size(360, 640), Size(390, 780), Size(420, 900)]) {
    testWidgets('fits $size: keypad and Add are on screen, no scrolling', (
      tester,
    ) async {
      await _pump(tester, _milk(), size: size);
      await _type(tester, '2000');
      expect(tester.takeException(), isNull);
      final zero = tester.getRect(find.text('0').last);
      final add = tester.getRect(find.textContaining('Add to cart ·'));
      expect(zero.bottom, lessThanOrEqualTo(size.height));
      expect(add.bottom, lessThanOrEqualTo(size.height));
      expect(find.byType(SingleChildScrollView), findsOneWidget); // chips only
    });
  }

  testWidgets('by amount: 2000 shows 555 g and adds 0.555 kg', (tester) async {
    final added = await _pump(tester, _milk());
    await _type(tester, '2000');
    expect(find.text('555 g'), findsOneWidget);
    await tester.tap(find.textContaining('Add to cart ·'));
    await tester.pump();
    expect(added.single.kg, '0.555');
    expect(added.single.money, '2000.00');
  });

  testWidgets('by weight: quarter kg chip shows the money', (tester) async {
    await _pump(tester, _milk());
    await tester.tap(find.text('By weight'));
    await tester.pump();
    await tester.tap(find.text('Quarter kg'));
    await tester.pump();
    expect(find.text('900 SDG'), findsOneWidget); // 250 g x 3,600
  });

  testWidgets('nothing typed: Add is disabled', (tester) async {
    final added = await _pump(tester, _milk());
    await tester.tap(find.text('Add to cart'));
    await tester.pump();
    expect(added, isEmpty);
  });

  testWidgets('more than the stock warns and cannot add', (tester) async {
    final added = await _pump(tester, _milk(stock: 0.3));
    await _type(tester, '2000');
    expect(find.textContaining('left'), findsWidgets);
    await tester.tap(find.textContaining('Add to cart ·'));
    await tester.pump();
    expect(added, isEmpty);
  });

  testWidgets('no price per kg: asks to set one', (tester) async {
    await _pump(tester, _milk(price: '0'));
    expect(
      find.text('Set a price per kg for this product first'),
      findsOneWidget,
    );
  });
}
