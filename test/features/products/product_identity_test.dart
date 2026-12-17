import 'package:amana_pos/core/sync/catalog_sync_marks.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_format.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_row.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

const _a = ProductData(
  id: 'a',
  name: 'A4 paper 1L',
  price: '324.60',
  sku: 'PAP-0001',
  isActive: true,
);
const _b = ProductData(
  id: 'b',
  name: 'A4 paper 1L',
  price: '139.58',
  barcode: '6001234567890',
  isActive: true,
);
const _c = ProductData(id: 'c', name: 'Plain', price: '1', isActive: true);

void main() {
  test('identity is the SKU, else the end of the barcode, else nothing', () {
    expect(productIdentity(_a), 'PAP-0001');
    expect(productIdentity(_b), '…567890');
    expect(productIdentity(_c), isNull);
    expect(
      productIdentity(const ProductData(barcode: '12345')),
      '12345',
      reason: 'a short code is shown whole',
    );
  });

  test('leading zeros of a barcode are kept', () {
    expect(
      productIdentity(const ProductData(barcode: '0000123456789')),
      '…456789',
    );
    expect(productIdentity(const ProductData(barcode: '000123')), '000123');
  });

  test('image-free catalogs are detected, image-heavy are not', () {
    expect(catalogIsMostlyImageless([_a, _b, _c]), isTrue);
    expect(
      catalogIsMostlyImageless([
        for (var i = 0; i < 10; i++)
          ProductData(id: '$i', name: 'p', thumbnailUrl: 'https://x/$i.jpg'),
      ]),
      isFalse,
    );
    expect(catalogIsMostlyImageless(const []), isFalse);
  });

  for (final locale in ['en', 'ar']) {
    for (final width in [320.0, 412.0]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('grid + list of similar names: no overflow '
            '$locale $width x$scale', (t) async {
          t.view.physicalSize = Size(width, 900);
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.reset);
          await t.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              locale: Locale(locale),
              localizationsDelegates: [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Scaffold(
                body: CustomScrollView(
                  slivers: [
                    SliverProductGrid(
                      products: const [_a, _b, _c],
                      isRestaurant: false,
                      // Pills ("Not synced" / "Sync failed") are the widest
                      // thing a compact tile holds.
                      syncMarks: const CatalogSyncMarks(
                        pending: {'a'},
                        failed: {'b'},
                      ),
                    ),
                    SliverProductListGroup(
                      products: const [_a, _b, _c],
                      isRestaurant: false,
                    ),
                  ],
                ),
              ),
            ),
          );
          await t.pump();
          expect(t.takeException(), isNull);
          expect(find.text('PAP-0001'), findsWidgets);
          expect(find.text('…567890'), findsWidgets);
        });
      }
    }
  }
}
