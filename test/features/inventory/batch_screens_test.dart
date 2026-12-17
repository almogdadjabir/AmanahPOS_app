import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/core/permissions/app_permissions.dart';
import 'package:amana_pos/core/sync/db_change_notifier.dart';
import 'package:amana_pos/features/business/data/models/responses/business_response_dto.dart';
import 'package:amana_pos/features/business/presentation/bloc/business_bloc.dart';
import 'package:amana_pos/features/inventory/data/local/expiry_report_store.dart';
import 'package:amana_pos/features/login/data/models/otp_verify_response.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_details/product_stock_panel.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/inventory_bloc.dart';
import 'package:amana_pos/features/inventory/presentation/expiry_batches_screen.dart';
import 'package:amana_pos/features/inventory/presentation/update_stock_screen.dart';
import 'package:amana_pos/features/inventory/presentation/widgets/product_batches.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/presentation/bloc/product_bloc.dart';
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

class _Inventory extends MockBloc<InventoryEvent, InventoryState>
    implements InventoryBloc {}

class _Business extends MockBloc<BusinessEvent, BusinessState>
    implements BusinessBloc {}

class _BusinessState extends Mock implements BusinessState {}

class _Products extends MockBloc<ProductEvent, ProductState>
    implements ProductBloc {}

class _Changes extends Mock implements DbChangeNotifier {}

Future<void> _real(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await t.pump(const Duration(milliseconds: 20));
  }
}

String _day(int plus) =>
    DateTime.now().add(Duration(days: plus)).toIso8601String().substring(0, 10);

const _product = ProductData(
  id: 'p1',
  name: 'Item 0001',
  trackInventory: true,
  stockLevel: 70,
);

void main() {
  late _Auth auth;
  late _Inventory inventory;
  late _Business business;
  late _Products products;

  /// Stock 70: 6 expired, 24 and 30 dated, 10 without a date.
  Future<void> seed(WidgetTester t) async {
    final (odb, db) = (await t.runAsync(() => openStockDb(3)))!;
    addTearDown(db.close);
    await t.runAsync(() async {
      await db.update('stock', {'quantity': 70}, where: "product_id = 'p1'");
      for (final (id, plus, qty) in [
        ('a', -3, 6),
        ('b', 5, 24),
        ('c', 45, 30),
      ]) {
        await db.insert('expiry_batches', {
          'id': id,
          'shop_id': 'shop1',
          'product_id': 'p1',
          'expiry_date': _day(plus),
          'alert_date': _day(plus - 7),
          'quantity': qty,
        });
      }
    });
    final changes = _Changes();
    when(() => changes.changes).thenAnswer((_) => const Stream.empty());
    await getIt.reset();
    getIt.registerSingleton<ExpiryReportStore>(ExpiryReportStore(db: odb));
    getIt.registerSingleton<DbChangeNotifier>(changes);
    addTearDown(getIt.reset);

    final state = _AuthState();
    when(() => state.permissions).thenReturn(
      const AppPermissions(
        businessType: AppBusinessType.shop,
        role: AppUserRole.owner,
      ),
    );
    when(
      () => state.profile,
    ).thenReturn(const User(id: 'u1', defaultShopId: 'shop1'));
    auth = _Auth();
    when(() => auth.state).thenReturn(state);
    inventory = _Inventory();
    when(() => inventory.state).thenReturn(InventoryState.initial());
    final businessState = _BusinessState();
    when(() => businessState.businessList).thenReturn([
      BusinessData(
        id: 't1',
        shops: [ShopData(id: 'shop1', name: 'Main shop', isActive: true)],
      ),
    ]);
    business = _Business();
    when(() => business.state).thenReturn(businessState);
    products = _Products();
    when(() => products.state).thenReturn(const ProductState());
  }

  Future<void> pump(
    WidgetTester t,
    Widget home, {
    Size size = const Size(800, 2400),
    Locale locale = const Locale('en'),
    double textScale = 1,
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: auth),
          BlocProvider<InventoryBloc>.value(value: inventory),
          BlocProvider<BusinessBloc>.value(value: business),
          BlocProvider<ProductBloc>.value(value: products),
        ],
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
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: home,
        ),
      ),
    );
    await _real(t);
  }

  testWidgets('the note field stays above the dock with the keyboard up', (
    t,
  ) async {
    await seed(t);
    await pump(
      t,
      const UpdateStockScreen(product: _product),
      size: const Size(390, 844),
    );
    final note = find.descendant(
      of: find.byType(DsRowTextField),
      matching: find.byType(TextField),
    );
    await t.scrollUntilVisible(
      find.byType(DsRowTextField),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await t.showKeyboard(note);
    t.view.viewInsets = const FakeViewPadding(bottom: 300);
    await _real(t);
    await t.pumpAndSettle();

    expect(
      t.getRect(note).bottom,
      lessThanOrEqualTo(t.getRect(find.byType(DsDock)).top),
    );
  });

  testWidgets('add stock: the date choice and what is on the shelf', (t) async {
    await seed(t);
    await pump(t, const UpdateStockScreen(product: _product));
    expect(find.text('No date'), findsOneWidget);
    expect(find.text('These units will not be followed'), findsOneWidget);
    expect(find.text('On the shelf now'), findsOneWidget);
    expect(find.byType(BatchCard), findsOneWidget);
    expect(find.text('Expired 3 days ago'), findsOneWidget);
    await t.tap(find.text('1 week'));
    await t.pump();
    expect(find.text('Makes a new batch of 1'), findsOneWidget);
  });

  testWidgets('remove: fill the expired units and see where they come from', (
    t,
  ) async {
    await seed(t);
    await pump(
      t,
      const UpdateStockScreen(product: _product, mode: UpdateStockMode.remove),
    );
    expect(find.text('6 units have expired'), findsOneWidget);
    await t.tap(find.text('Fill 6'));
    await t.pump();
    // The expired batch, although 10 units have no date.
    expect(find.text('6 → 0'), findsOneWidget);
    expect(find.text('Without a date'), findsNothing);
  });

  testWidgets('count: a lower number comes out of undated stock first', (
    t,
  ) async {
    await seed(t);
    await pump(
      t,
      const UpdateStockScreen(product: _product, mode: UpdateStockMode.count),
    );
    expect(find.text('Comes out of'), findsNothing);
  });

  testWidgets('count on a negative balance starts empty and shows the impact', (
    t,
  ) async {
    await seed(t);
    const negative = ProductData(
      id: 'p1',
      name: 'A4 paper 5kg',
      trackInventory: true,
      stockLevel: -85,
      unit: 'kg',
    );
    await pump(
      t,
      const UpdateStockScreen(product: negative, mode: UpdateStockMode.count),
    );
    // Not "Set count to 0": nothing was counted yet.
    expect(find.textContaining('Set count to'), findsNothing);
    expect(find.text('Enter a quantity'), findsOneWidget);
    expect(find.textContaining('Negative stock'), findsOneWidget);
    expect(find.textContaining('85 below zero'), findsOneWidget);
    expect(
      t
          .widget<DsButton>(find.widgetWithText(DsButton, 'Enter a quantity'))
          .onPressed,
      isNull,
    );

    await t.enterText(find.byType(EditableText).first, '0');
    await t.pump();
    // Recorded -85, counted 0, difference +85, new 0.
    expect(find.text('-85 kg'), findsWidgets);
    expect(find.text('+85'), findsOneWidget);
    expect(find.text('Set count to 0'), findsOneWidget);
  });

  testWidgets('Arabic-Indic digits typed in a quantity are understood', (
    t,
  ) async {
    await seed(t);
    await pump(t, const UpdateStockScreen(product: _product));
    await t.enterText(find.byType(EditableText).first, '٥');
    await t.pump();
    expect(find.text('Add 5'), findsOneWidget);
  });

  testWidgets('all batches: sections by urgency, remove on the expired', (
    t,
  ) async {
    await seed(t);
    await pump(t, const ExpiryBatchesRoute(arguments: {'shop_id': 'shop1'}));
    expect(find.text('Expired'), findsOneWidget);
    expect(find.text('This week'), findsOneWidget);
    expect(find.text('Later'), findsOneWidget);
    expect(find.text('This month'), findsNothing);
    expect(find.byType(DsChip), findsNothing);
    expect(find.widgetWithText(DsButton, 'Remove'), findsOneWidget);
    await t.tap(find.widgetWithText(DsButton, 'Remove'));
    await t.pumpAndSettle();
    expect(find.textContaining('Remove 6 × Item 0001'), findsOneWidget);
  });

  testWidgets('product page: how many batches, what expired, oldest first', (
    t,
  ) async {
    await seed(t);
    await pump(
      t,
      const Scaffold(
        body: SingleChildScrollView(
          child: ProductStockPanel(product: _product),
        ),
      ),
    );
    expect(find.text('3 batches'), findsOneWidget);
    expect(find.text('6 units expired'), findsOneWidget);
    expect(find.byType(BatchCard), findsOneWidget);
  });

  for (final (name, screen) in <(String, Widget)>[
    ('add', const UpdateStockScreen(product: _product)),
    (
      'remove',
      const UpdateStockScreen(product: _product, mode: UpdateStockMode.remove),
    ),
    ('batches', const ExpiryBatchesRoute(arguments: {'shop_id': 'shop1'})),
  ]) {
    testWidgets('Arabic on a narrow phone with large text: $name', (t) async {
      await seed(t);
      await pump(
        t,
        screen,
        size: const Size(360, 740),
        locale: const Locale('ar'),
        textScale: 2,
      );
      final e = t.takeException();
      if (e is FlutterError) debugPrint(e.toStringDeep());
      expect(e, isNull);
    });
  }
}
