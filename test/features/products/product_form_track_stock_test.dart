import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/features/business/data/models/responses/business_response_dto.dart';
import 'package:amana_pos/features/business/presentation/bloc/business_bloc.dart';
import 'package:amana_pos/features/dashboard/presentation/bloc/dashboard_summary_bloc.dart';
import 'package:amana_pos/features/login/data/models/otp_verify_response.dart';
import 'package:amana_pos/features/products/data/model/request/update_product_request_dto.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/presentation/bloc/product_bloc.dart';
import 'package:amana_pos/features/products/presentation/product_form_screen.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_form_widgets.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _MockProducts extends MockBloc<ProductEvent, ProductState>
    implements ProductBloc {}

class _MockBusiness extends MockBloc<BusinessEvent, BusinessState>
    implements BusinessBloc {}

class _MockDashboard
    extends MockBloc<DashboardSummaryEvent, DashboardSummaryState>
    implements DashboardSummaryBloc {}

class _FakeProductEvent extends Fake implements ProductEvent {}

ProductData _product({required bool tracked}) => ProductData(
  id: 'p1',
  name: 'Tea',
  price: '5.00',
  category: 'c1',
  categoryName: 'Drinks',
  unit: 'pcs',
  isActive: true,
  trackInventory: tracked,
  stockLevel: 3,
);

void main() {
  late _MockAuth auth;
  late _MockProducts products;
  late _MockBusiness business;
  late _MockDashboard dashboard;

  setUpAll(() => registerFallbackValue(_FakeProductEvent()));

  setUp(() {
    auth = _MockAuth();
    products = _MockProducts();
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
      initialState: const ProductState(),
    );
    whenListen(
      business,
      const Stream<BusinessState>.empty(),
      initialState: const BusinessState(),
    );
  });

  Future<void> open(WidgetTester tester, {ProductData? product}) async {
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
          locale: const Locale('en'),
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

  Finder trackSwitch() => find.widgetWithText(DsSwitchRow, 'Track stock');

  bool switchValue(WidgetTester tester) =>
      tester.widget<DsSwitch>(find.byType(DsSwitch)).value;

  testWidgets('edit product: the form starts below the app bar', (
    tester,
  ) async {
    await open(tester, product: _product(tracked: true));

    expect(
      tester.getTopLeft(find.byType(FormPhotoTile)).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(find.byType(DsNavBar)).dy),
    );
  });

  testWidgets('new product: tracked by default, off hides starting stock', (
    tester,
  ) async {
    await open(tester);

    expect(trackSwitch(), findsOneWidget);
    expect(switchValue(tester), isTrue);
    expect(find.text('Starting stock'), findsOneWidget);

    await tester.tap(find.byType(DsSwitch));
    await tester.pumpAndSettle();

    expect(switchValue(tester), isFalse);
    expect(find.text('Starting stock'), findsNothing);
  });

  testWidgets('edit tracked product: switch off hides stock and alerts, '
      'save carries track_inventory false', (tester) async {
    await open(tester, product: _product(tracked: true));

    expect(switchValue(tester), isTrue);
    expect(find.text('Low stock alert'), findsOneWidget);

    await tester.tap(find.byType(DsSwitch));
    await tester.pumpAndSettle();

    expect(find.text('Low stock alert'), findsNothing);
    expect(find.text('Stock'), findsNothing);

    await tester.tap(find.text('Save'));
    await tester.pump();

    final event =
        verify(() => products.add(captureAny())).captured.single
            as OnUpdateProduct;
    final UpdateProductRequestDto dto = event.dto;
    expect(dto.trackInventory, isFalse);
    expect(dto.minStockLevel, isNull);
  });

  testWidgets('edit untracked product: switch is off and can be turned on', (
    tester,
  ) async {
    await open(tester, product: _product(tracked: false));

    expect(switchValue(tester), isFalse);
    expect(find.text('Low stock alert'), findsNothing);

    await tester.tap(find.byType(DsSwitch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pump();

    final event =
        verify(() => products.add(captureAny())).captured.single
            as OnUpdateProduct;
    expect(event.dto.trackInventory, isTrue);
  });
}
