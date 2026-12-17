import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/core/features/business_features.dart';
import 'package:amana_pos/core/permissions/app_permissions.dart';
import 'package:amana_pos/features/inventory/data/local/stock_list_store.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/stock_list_cubit.dart';
import 'package:amana_pos/features/inventory/presentation/inventory_screen.dart';
import 'package:amana_pos/features/inventory/presentation/stock_finder_screen.dart';
import 'package:amana_pos/features/inventory/presentation/widgets/stock_widgets.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'stock_test_db.dart';

class _Auth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _AuthState extends Mock implements AuthState {}

class _Features extends Mock implements BusinessFeaturesService {}

/// Database answers arrive in real time and each await hop needs a pump.
Future<void> _real(WidgetTester t, [int ms = 20]) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
    await t.pump(const Duration(milliseconds: 20));
  }
}

void main() {
  late _Features features;
  setUpAll(() {
    features = _Features();
    when(() => features.current).thenReturn(const BusinessFeatures());
    when(() => features.changes).thenAnswer((_) => const Stream.empty());
    if (getIt.isRegistered<BusinessFeaturesService>()) {
      getIt.unregister<BusinessFeaturesService>();
    }
    getIt.registerSingleton<BusinessFeaturesService>(features);
  });

  Future<(StockListCubit, dynamic)> pump(
    WidgetTester t, {
    required int products,
    bool lowOutOnly = false,
    Locale locale = const Locale('en'),
    Size size = const Size(800, 2400),
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final (odb, db) = (await t.runAsync(
      () => openStockDb(products, categorised: true),
    ))!;
    if (lowOutOnly) {
      await t.runAsync(() => db.update('stock', {'quantity': 50}));
    }
    final authState = _AuthState();
    when(() => authState.permissions).thenReturn(
      const AppPermissions(
        businessType: AppBusinessType.shop,
        role: AppUserRole.owner,
      ),
    );
    final auth = _Auth();
    when(() => auth.state).thenReturn(authState);
    final cubit = StockListCubit(
      store: StockListStore(db: odb),
      shopId: 'shop1',
    );
    await t.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: auth,
        child: MaterialApp(
          theme: AppTheme.withDs(
            AppTheme.light,
            isDark: false,
            isBigFont: false,
          ),
          locale: locale,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: InventoryScreen(cubit: cubit, shopId: 'shop1'),
        ),
      ),
    );
    await _real(t);
    await t.pump(const Duration(milliseconds: 100));
    addTearDown(() async {
      await cubit.close();
      await db.close();
    });
    return (cubit, db);
  }

  testWidgets('lists what needs attention with big quantities and chips', (
    t,
  ) async {
    await pump(t, products: 120);
    expect(find.text('Stock'), findsWidgets);
    expect(find.widgetWithText(DsButton, 'Count'), findsOneWidget);
    expect(find.text('Add stock'), findsOneWidget);
    expect(find.textContaining('Needs attention'), findsWidgets);
    expect(find.textContaining('All'), findsWidgets);
    expect(find.textContaining('12'), findsWidgets); // 6 low + 6 out
    expect(find.text('Out'), findsWidgets);
    expect(find.textContaining('Low · min 10'), findsWidgets);
    // The old dashboard tiles and the top-right plus are gone.
    expect(find.text('Expiry report'), findsNothing);
    expect(find.text('Receive stock'), findsNothing);
  });

  testWidgets('empty attention state says everything is stocked', (t) async {
    await pump(t, products: 30, lowOutOnly: true);
    expect(find.text('Everything is stocked'), findsOneWidget);
    expect(find.textContaining('Search or open All'), findsOneWidget);
  });

  testWidgets('search finds products beyond the first page, in All', (t) async {
    final (cubit, _) = await pump(t, products: 300);
    await t.enterText(find.byType(TextField).first, 'Item 0299');
    await t.pump(const Duration(milliseconds: 400));
    await _real(t);
    await t.pump(const Duration(milliseconds: 100));
    expect(cubit.state.query, 'Item 0299');
    expect(find.widgetWithText(StockRowTile, 'Item 0299'), findsOneWidget);
    // No result: a clear message.
    await t.enterText(find.byType(TextField).first, 'nothing-like-this');
    await t.pump(const Duration(milliseconds: 400));
    await _real(t);
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('No product matches your search.'), findsOneWidget);
  });

  testWidgets('the All chip lists every product lazily', (t) async {
    final (cubit, _) = await pump(t, products: 300);
    await t.tap(find.textContaining('All').first);
    await _real(t);
    await t.pump(const Duration(milliseconds: 100));
    expect(cubit.state.filter, StockFilter.all);
    expect(find.widgetWithText(StockRowTile, 'Item 0001'), findsOneWidget);
    // Only a handful of rows are built for 300 products.
    expect(find.byType(StockRowTile).evaluate().length, lessThan(60));
    expect(cubit.loadedPages, lessThanOrEqualTo(8));
  });

  testWidgets('the category chip filters the list and its counts', (t) async {
    final (cubit, _) = await pump(t, products: 120);
    expect(
      find.textContaining('120 products with tracked stock'),
      findsOneWidget,
    );
    await t.tap(find.text('Category'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Drinks'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await _real(t);
    await t.pump(const Duration(milliseconds: 100));
    expect(cubit.state.categoryId, 'c1');
    expect(
      find.textContaining('30 products with tracked stock'),
      findsOneWidget,
    );
    expect(find.widgetWithText(DsChip, 'Drinks'), findsOneWidget);
    expect(find.widgetWithText(DsChip, 'Category'), findsNothing);
  });

  testWidgets('rows sit in one card rounded at the top and the bottom', (
    t,
  ) async {
    await pump(t, products: 60); // 6 rows need attention
    BorderRadius radiusAround(Finder row) =>
        t
                .widget<ClipRSuperellipse>(
                  find
                      .ancestor(
                        of: row,
                        matching: find.byType(ClipRSuperellipse),
                      )
                      .first,
                )
                .borderRadius
            as BorderRadius;
    final rows = find.byType(StockRowTile);
    expect(rows, findsNWidgets(6));
    final first = radiusAround(rows.first);
    final last = radiusAround(rows.last);
    expect(first.topLeft.x, greaterThan(0));
    expect(first.bottomLeft.x, 0);
    expect(last.bottomLeft.x, first.topLeft.x);
    // Dividers between rows only.
    expect(
      find.descendant(
        of: find.byType(DsSliverList),
        matching: find.byType(DsDivider),
      ),
      findsNWidgets(5),
    );
  });

  testWidgets('a narrow Arabic phone fits the title row and the chips', (
    t,
  ) async {
    await pump(
      t,
      products: 60,
      locale: const Locale('ar'),
      size: const Size(360, 740),
    );
    expect(t.takeException(), isNull);
  });

  testWidgets('Arabic renders right to left', (t) async {
    await pump(t, products: 60, locale: const Locale('ar'));
    expect(find.text('المخزون'), findsWidgets);
  });

  testWidgets('Count is hidden when the business turned it off', (t) async {
    when(
      () => features.current,
    ).thenReturn(const BusinessFeatures(stockCount: false));
    when(() => features.changes).thenAnswer(
      (_) => Stream.value(const BusinessFeatures(stockCount: false)),
    );
    addTearDown(() {
      when(() => features.current).thenReturn(const BusinessFeatures());
      when(() => features.changes).thenAnswer((_) => const Stream.empty());
    });
    await pump(t, products: 30);
    await t.pump();
    expect(find.widgetWithText(DsButton, 'Count'), findsNothing);
    expect(find.text('Add stock'), findsOneWidget);
  });

  group('Add stock finder', () {
    testWidgets('opens with recent and low lists; typing narrows; add shows '
        'banner, tray and undo', (t) async {
      t.view.physicalSize = const Size(800, 2400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final (odb, db) = (await t.runAsync(() => openStockDb(100)))!;
      addTearDown(db.close);
      final store = StockListStore(db: odb);
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.withDs(
            AppTheme.light,
            isDark: false,
            isBigFont: false,
          ),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: StockFinderScreen(
            shopId: 'shop1',
            store: store,
            openUpdate: (context, row) async {
              await db.update(
                'stock',
                {'quantity': 74},
                where: 'product_id = ?',
                whereArgs: [row.id],
              );
            },
          ),
        ),
      );
      await _real(t);
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('Low or out of stock'), findsOneWidget);
      expect(find.byType(EditableText), findsOneWidget);

      await t.enterText(find.byType(TextField), 'Item 0007');
      await t.pump(const Duration(milliseconds: 400));
      await _real(t);
      await t.pump(const Duration(milliseconds: 100));
      expect(find.widgetWithText(StockRowTile, 'Item 0007'), findsOneWidget);
      expect(find.widgetWithText(StockRowTile, 'Item 0008'), findsNothing);

      await t.tap(find.widgetWithText(StockRowTile, 'Item 0007'));
      await _real(t);
      await t.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const ValueKey('finder-banner')), findsOneWidget);
      expect(find.textContaining('Added 24 to Item 0007'), findsOneWidget);
      expect(find.byKey(const ValueKey('finder-tray')), findsOneWidget);
      expect(find.text('1 product added'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
    });
  });
}
