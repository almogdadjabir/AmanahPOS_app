import 'package:amana_pos/features/category/data/models/responses/category_response_dto.dart';
import 'package:amana_pos/features/category/presentation/widgets/add_products_sheet.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

const _paperA = ProductData(
  id: 'id-a',
  name: 'A4 paper 1L',
  price: '324.60',
  sku: 'PAP-A',
  category: 'c9',
  categoryName: 'Stationery',
  isActive: true,
);
const _paperB = ProductData(
  id: 'id-b',
  name: 'A4 paper 1L',
  price: '139.58',
  sku: 'PAP-B',
  category: 'c9',
  categoryName: 'Stationery',
  isActive: true,
);

void main() {
  List<String>? movedIds;
  String? movedTo;
  String? moveError;

  setUp(() {
    movedIds = null;
    movedTo = null;
    moveError = null;
  });

  Future<void> open(WidgetTester t) async {
    t.view.physicalSize = const Size(800, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('en'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showAddProductsSheet(
                context,
                category: const CategoryData(id: 'c1', name: 'Drinks'),
                load: () async => [_paperA, _paperB],
                move: (ids, to) async {
                  movedIds = ids;
                  movedTo = to;
                  return moveError;
                },
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
  }

  testWidgets('same-name products show their code, price and category', (
    t,
  ) async {
    await open(t);
    expect(find.text('A4 paper 1L'), findsNWidgets(2));
    expect(find.textContaining('PAP-A'), findsOneWidget);
    expect(find.textContaining('324.60'), findsOneWidget);
    expect(find.textContaining('PAP-B'), findsOneWidget);
    expect(find.textContaining('139.58'), findsOneWidget);
    expect(find.textContaining('In Stationery'), findsNWidgets(2));
    expect(find.textContaining('moves it out'), findsOneWidget);
  });

  testWidgets('the picked product, not its name, is moved', (t) async {
    await open(t);
    await t.tap(find.textContaining('PAP-B'));
    await t.pump();
    await t.tap(find.textContaining('Move 1 product here'));
    await t.pumpAndSettle();
    expect(movedIds, ['id-b']);
    expect(movedTo, 'c1');
  });

  testWidgets('searching by code keeps an earlier selection', (t) async {
    await open(t);
    await t.tap(find.textContaining('PAP-A'));
    await t.pump();
    await t.enterText(find.byType(TextField), 'PAP-B');
    await t.pumpAndSettle();
    expect(find.textContaining('PAP-A'), findsNothing);
    await t.tap(find.textContaining('PAP-B ·'));
    await t.pump();
    expect(find.textContaining('Move 2 products here'), findsOneWidget);
  });

  testWidgets('a failed move keeps the sheet and the selection', (t) async {
    moveError = 'No product was moved.';
    await open(t);
    await t.tap(find.textContaining('PAP-A'));
    await t.pump();
    await t.tap(find.textContaining('Move 1 product here'));
    await t.pumpAndSettle();
    expect(find.textContaining('Move 1 product here'), findsOneWidget);
  });
}
