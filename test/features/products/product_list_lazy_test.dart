import 'package:amana_pos/core/sync/catalog_sync_marks.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_row.dart';
import 'package:amana_pos/features/products/presentation/widgets/sliver_product_collection.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

List<ProductData> _products(int n) => [
  for (var i = 0; i < n; i++)
    ProductData(id: 'id$i', name: 'Product $i', price: '1.00', isActive: true),
];

Future<void> _pump(WidgetTester t, Widget sliver) async {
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
      home: Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: sliver,
            ),
          ],
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('a 5000 product list builds only the rows near the viewport', (
    t,
  ) async {
    await _pump(
      t,
      SliverProductListGroup(products: _products(5000), isRestaurant: true),
    );

    final built = find.byType(ProductRow).evaluate().length;
    expect(built, greaterThan(0));
    expect(built, lessThan(40));
    expect(find.text('Product 0'), findsOneWidget);
    expect(find.text('Product 4999'), findsNothing);

    // Scrolling to the end builds the last row (and keeps the count low).
    await t.dragUntilVisible(
      find.text('Product 4999'),
      find.byType(CustomScrollView),
      const Offset(0, -20000),
      maxIteration: 400,
    );
    expect(find.byType(ProductRow).evaluate().length, lessThan(40));
  });

  testWidgets('a 5000 product grid builds only the tiles near the viewport', (
    t,
  ) async {
    await _pump(
      t,
      SliverProductGrid(
        products: _products(5000),
        isRestaurant: true,
        syncMarks: CatalogSyncMarks.none,
      ),
    );
    final built = find.byType(ProductGridTile).evaluate().length;
    expect(built, greaterThan(0));
    expect(built, lessThan(30));
  });

  testWidgets('a single product still renders (first and last slice)', (
    t,
  ) async {
    await _pump(
      t,
      SliverProductListGroup(products: _products(1), isRestaurant: true),
    );
    expect(find.byType(ProductRow), findsOneWidget);
  });

  testWidgets('SliverProductCollection renders the list or the grid', (
    t,
  ) async {
    await _pump(
      t,
      SliverProductCollection(
        products: _products(3),
        isGrid: false,
        isRestaurant: true,
      ),
    );
    expect(find.byType(ProductRow), findsNWidgets(3));
    expect(find.byType(ProductGridTile), findsNothing);

    await _pump(
      t,
      SliverProductCollection(
        products: _products(3),
        isGrid: true,
        isRestaurant: true,
      ),
    );
    expect(find.byType(ProductGridTile), findsNWidgets(3));
    expect(find.byType(ProductRow), findsNothing);
  });
}
