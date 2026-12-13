import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/core/fx/fx_pricing.dart';
import 'package:amana_pos/features/business/data/models/responses/business_response_dto.dart';
import 'package:amana_pos/features/business/presentation/bloc/business_bloc.dart';
import 'package:amana_pos/features/category/data/models/responses/category_response_dto.dart';
import 'package:amana_pos/features/category/presentation/bloc/category_bloc.dart';
import 'package:amana_pos/features/category/presentation/category_form_screen.dart';
import 'package:amana_pos/features/dashboard/presentation/bloc/dashboard_summary_bloc.dart';
import 'package:amana_pos/features/fx_pricing/presentation/forms/fx_form_data.dart';
import 'package:amana_pos/features/login/data/models/otp_verify_response.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/presentation/bloc/product_bloc.dart';
import 'package:amana_pos/features/products/presentation/product_form_screen.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _MockProducts extends MockBloc<ProductEvent, ProductState>
    implements ProductBloc {}

class _MockCategories extends MockBloc<CategoryEvent, CategoryState>
    implements CategoryBloc {}

class _MockBusiness extends MockBloc<BusinessEvent, BusinessState>
    implements BusinessBloc {}

class _MockDashboard
    extends MockBloc<DashboardSummaryEvent, DashboardSummaryState>
    implements DashboardSummaryBloc {}

class _FakeProductEvent extends Fake implements ProductEvent {}

class _FakeCategoryEvent extends Fake implements CategoryEvent {}

FxFormData _fxData({Decimal? rate, bool hasRate = true}) => FxFormData(
  currency: 'USD',
  nameEn: 'US Dollar',
  nameAr: 'دولار أمريكي',
  rate: hasRate ? (rate ?? Decimal.parse('6600')) : null,
  settings: FxSettings(
    enabled: true,
    defaultMarginPct: Decimal.parse('12'),
    roundingStep: Decimal.parse('1000'),
    roundingMode: 'nearest',
  ),
  categories: {
    'c1': FxCategory(id: 'c1', marginPct: Decimal.parse('10')),
    'c2': const FxCategory(id: 'c2'),
  },
  categoryNames: const {'c1': 'Phones', 'c2': 'Misc'},
);

ProductData _product({
  bool linked = false,
  String category = 'c1',
  String? cost,
  String? margin,
}) => ProductData(
  id: 'p1',
  name: 'iPhone 15',
  price: '6500000.00',
  costPrice: '5800000.00',
  category: category,
  categoryName: category == 'c1' ? 'Phones' : 'Misc',
  unit: 'pcs',
  isActive: true,
  trackInventory: false,
  fxLinked: linked,
  costForeign: cost,
  fxMarginPct: margin,
);

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  late _MockAuth auth;
  late _MockProducts products;
  late _MockCategories categories;
  late _MockBusiness business;
  late _MockDashboard dashboard;

  setUpAll(() {
    registerFallbackValue(_FakeProductEvent());
    registerFallbackValue(_FakeCategoryEvent());
  });

  tearDown(() {
    // Back to the real loader (it finds no service and returns null).
    fxFormDataLoader = () async => null;
  });

  setUp(() {
    auth = _MockAuth();
    products = _MockProducts();
    categories = _MockCategories();
    business = _MockBusiness();
    dashboard = _MockDashboard();
    whenListen(
      dashboard,
      const Stream<DashboardSummaryState>.empty(),
      initialState: const DashboardSummaryState(),
    );
    whenListen(
      auth,
      const Stream<AuthState>.empty(),
      initialState: AuthState(
        isLoggedIn: true,
        profile: User(id: 'u1', role: 'owner'),
        defaultBusiness: BusinessData(id: 't1', businessType: 'shop'),
      ),
    );
    whenListen(
      products,
      const Stream<ProductState>.empty(),
      initialState: ProductState(
        categories: [
          CategoryData(id: 'c1', name: 'Phones'),
          CategoryData(id: 'c2', name: 'Misc'),
        ],
      ),
    );
    // A stream that stays open: the form waits on it after Save.
    whenListen(
      categories,
      StreamController<CategoryState>.broadcast().stream,
      initialState: const CategoryState(),
    );
    whenListen(
      business,
      const Stream<BusinessState>.empty(),
      initialState: const BusinessState(),
    );
  });

  Future<void> openProduct(
    WidgetTester tester, {
    ProductData? product,
    FxFormData? fx,
    Locale locale = const Locale('en'),
  }) async {
    fxFormDataLoader = () async => fx;
    _phone(tester);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: auth),
          BlocProvider<ProductBloc>.value(value: products),
          BlocProvider<BusinessBloc>.value(value: business),
          BlocProvider<DashboardSummaryBloc>.value(value: dashboard),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => openProductForm(context, product: product),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> openCategory(
    WidgetTester tester, {
    CategoryData? category,
    FxFormData? fx,
    Locale locale = const Locale('en'),
  }) async {
    fxFormDataLoader = () async => fx;
    _phone(tester);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [BlocProvider<CategoryBloc>.value(value: categories)],
        child: MaterialApp(
          theme: AppTheme.light,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => openCategoryForm(context, category: category),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Finder field(String hint) => find.widgetWithText(TextField, hint);

  group('product form', () {
    testWidgets('dollar pricing off: nothing of it shows', (tester) async {
      await openProduct(tester, product: _product(), fx: null);
      expect(find.text('Price follows the dollar'), findsNothing);
      expect(find.text('Price'), findsOneWidget);
    });

    testWidgets('linked, own profit: live locked price at the rate', (
      tester,
    ) async {
      await openProduct(
        tester,
        product: _product(linked: true, cost: '900', margin: '15'),
        fx: _fxData(),
      );
      expect(find.text('Price follows the dollar'), findsOneWidget);
      expect(find.text('Cost in US dollars'), findsOneWidget);
      expect(find.text('Profit 15% is set on this product.'), findsOneWidget);
      expect(find.text('6,831,000'), findsOneWidget);
      expect(find.text('5,940,000'), findsOneWidget);
      expect(
        find.text(
          'Worked out from today’s rate, 6,600. To type a price yourself, '
          'turn the switch off.',
        ),
        findsOneWidget,
      );
      // The plain Price input is gone while linked.
      expect(find.text('Price'), findsNothing);

      // Typing a new cost recalculates on the spot.
      await tester.enterText(find.byType(TextField).at(1), '1000');
      await tester.pump();
      expect(find.text('7,590,000'), findsOneWidget);
    });

    testWidgets('linked, profit inherited from the category', (tester) async {
      await openProduct(
        tester,
        product: _product(linked: true, cost: '180'),
        fx: _fxData(),
      );
      expect(field('Same as Phones'), findsOneWidget);
      expect(
        find.textContaining('Using 10% from the category “Phones”'),
        findsOneWidget,
      );
    });

    testWidgets('linked, inherited from the shop', (tester) async {
      await openProduct(
        tester,
        product: _product(linked: true, cost: '180', category: 'c2'),
        fx: _fxData(),
      );
      expect(field('Same as shop'), findsOneWidget);
      expect(
        find.textContaining('Using 12% from the shop setting'),
        findsOneWidget,
      );
    });

    testWidgets('switch off: plain editable price, manual note', (
      tester,
    ) async {
      await openProduct(tester, product: _product(), fx: _fxData());
      expect(find.text('Selling price'), findsOneWidget);
      expect(find.text('Cost price'), findsOneWidget);
      expect(
        find.text(
          'This price stays until you change it. It does not move with the '
          'dollar.',
        ),
        findsOneWidget,
      );
      expect(find.text('Cost in US dollars'), findsNothing);
    });

    testWidgets('no rate yet: info card, existing product keeps its price', (
      tester,
    ) async {
      await openProduct(
        tester,
        product: _product(linked: true, cost: '900', margin: '15'),
        fx: _fxData(hasRate: false),
      );
      expect(
        find.text(
          'No dollar rate has been confirmed yet. Confirm today’s rate and '
          'this price fills in.',
        ),
        findsOneWidget,
      );
      expect(find.text('6,500,000'), findsOneWidget);
    });

    testWidgets('no rate yet: a NEW linked product cannot be saved', (
      tester,
    ) async {
      await openProduct(tester, fx: _fxData(hasRate: false));
      await tester.enterText(find.byType(TextField).first, 'Phone');
      await tester.pump();
      // Switch on (the second switch: the first is Track stock? no: restaurant
      // aside, the dollar switch comes first).
      await tester.tap(find.byType(DsSwitch).first);
      await tester.pumpAndSettle();
      await tester.enterText(field('0').first, '900');
      await tester.pump();
      expect(
        find.text(
          'Confirm today’s rate first, then add a product that follows the '
          'dollar.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Save'));
      await tester.pump();
      verifyNever(() => products.add(any()));
    });

    testWidgets('save sends the dollar fields with no price', (tester) async {
      await openProduct(
        tester,
        product: _product(linked: true, cost: '900', margin: '15'),
        fx: _fxData(),
      );
      await tester.tap(find.text('Save'));
      await tester.pump();
      final e =
          verify(() => products.add(captureAny())).captured.single
              as OnUpdateProduct;
      expect(e.fx!.linked, isTrue);
      expect(e.fx!.costForeign, '900');
      expect(e.fx!.marginPct, '15');
      expect(e.dto.costPrice, isNull);
    });

    testWidgets('turning the switch off keeps the last price as the start', (
      tester,
    ) async {
      await openProduct(
        tester,
        product: _product(linked: true, cost: '900', margin: '15'),
        fx: _fxData(),
      );
      await tester.tap(find.byType(DsSwitch).first);
      await tester.pumpAndSettle();
      expect(find.text('6831000.00'), findsOneWidget);
      await tester.tap(find.text('Save'));
      await tester.pump();
      final e =
          verify(() => products.add(captureAny())).captured.single
              as OnUpdateProduct;
      expect(e.fx!.linked, isFalse);
      expect(e.dto.price, '6831000.00');
    });

    testWidgets('Arabic: right-to-left, no overflow', (tester) async {
      await openProduct(
        tester,
        product: _product(linked: true, cost: '900', margin: '15'),
        fx: _fxData(),
        locale: const Locale('ar'),
      );
      expect(find.text('السعر يتبع الدولار'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('category form', () {
    testWidgets('off: no dollar section', (tester) async {
      await openCategory(tester, fx: null);
      expect(find.text("Don’t follow the rate"), findsNothing);
    });

    testWidgets('follows the rate: profit field, help text', (tester) async {
      await openCategory(
        tester,
        category: CategoryData(id: 'c1', name: 'Phones', fxMarginPct: '10'),
        fx: _fxData(),
      );
      expect(find.text('DOLLAR PRICING'), findsOneWidget);
      expect(find.text('Profit'), findsOneWidget);
      expect(
        find.text(
          'Applies to every product here that follows the dollar, unless the '
          'product has its own profit.',
        ),
        findsOneWidget,
      );
      expect(find.text('Not used'), findsNothing);
    });

    testWidgets('never follows: profit greyed, no help text', (tester) async {
      await openCategory(
        tester,
        category: CategoryData(id: 'c1', name: 'Drinks', fxExcluded: true),
        fx: _fxData(),
      );
      expect(find.text('Not used'), findsOneWidget);
      expect(find.textContaining('Applies to every product'), findsNothing);
    });

    testWidgets('save sends the profit and the switch', (tester) async {
      await openCategory(
        tester,
        category: CategoryData(id: 'c1', name: 'Phones', fxMarginPct: '10'),
        fx: _fxData(),
      );
      await tester.tap(find.byType(DsSwitch).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pump();
      final e =
          verify(() => categories.add(captureAny())).captured.single
              as OnEditCategory;
      expect(e.fx!.excluded, isTrue);
      expect(e.fx!.marginPct, '10');
    });

    testWidgets('new category: shop default shown as the placeholder', (
      tester,
    ) async {
      await openCategory(tester, fx: _fxData());
      expect(field('Same as shop (12%)'), findsOneWidget);
    });
  });
}
