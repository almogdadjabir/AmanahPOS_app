import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/core/sync/sync_scope.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/features/customers/data/customer_profile_reader.dart';
import 'package:amana_pos/features/customers/data/models/responses/customer_response_dto.dart';
import 'package:amana_pos/features/customers/data/repository_impl/customer_repo_impl.dart';
import 'package:amana_pos/features/customers/domain/customer_service.dart';
import 'package:amana_pos/features/customers/domain/usecases/customer_usecase.dart';
import 'package:amana_pos/features/customers/presentation/bloc/customers_bloc.dart';
import 'package:amana_pos/features/customers/presentation/customer_detail_screen.dart';
import 'package:amana_pos/features/customers/presentation/customers_screen.dart';
import 'package:amana_pos/features/debts/data/debt_reader.dart';
import 'package:amana_pos/features/main_screen/presentation/bloc/navigation_bloc.dart';
import 'package:amana_pos/features/pos/domain/usecases/pos_usecase.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../core/sync/support/test_db.dart';
import '../pos/support/sale_fixture.dart';

class _PosUseCaseMock extends Mock implements PosUseCase {}

class _Auth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

void main() {
  late SaleFixture f;
  late _Auth auth;
  late CustomersBloc bloc;
  late CustomerProfileReader reader;
  late DebtReader debts;

  Future<void> seed(WidgetTester t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.runAsync(() async {
      f = await SaleFixture.on(await openTestDb());
      SyncScope.current = kScope;
      await f.seedShop(kShop, businessId: 'b1');
      await f.db.insert('customers', {
        'id': 'c1',
        'name': 'Ahmed Hassan',
        'phone': '0912345678',
        'json':
            '{"name":"Ahmed Hassan","phone":"0912345678","notes":"Pays monthly","is_active":true}',
      });
      await f.db.insert('sales', {
        'id': 's1',
        'shop_id': kShop,
        'customer_id': 'c1',
        'status': 'completed',
        'payment_method': 'credit',
        'subtotal': '1500',
        'discount': '0',
        'tax_amount': '0',
        'net_amount': '1500',
        'local_receipt_number': 'R-00007',
        'occurred_at': '2026-11-01T10:00:00.000Z',
        'sync_state': 'synced',
      });
      final service = CustomerService(writer: f.writer);
      bloc = CustomersBloc(
        useCase: CustomerUseCase(
          repository: CustomerRepoImpl(
            writer: f.writer,
            service: () => service,
          ),
        ),
        searchDebounce: Duration.zero,
        changes: f.notifier.changes,
      );
      reader = CustomerProfileReader(
        db: f.odb,
        notifier: f.notifier,
        outbox: f.outbox,
        tenantId: () => 'b1',
      );
      debts = DebtReader(db: f.odb, notifier: f.notifier);
    });
    if (!getIt.isRegistered<BusinessClock>()) {
      getIt.registerSingleton<BusinessClock>(
        BusinessClock(timezone: () => 'Africa/Khartoum'),
      );
    }
    auth = _Auth();
    when(() => auth.state).thenReturn(AuthState.initial());
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());
    addTearDown(() async {
      await t.runAsync(() async {
        await bloc.close();
        SyncScope.current = null;
        f.notifier.dispose();
        await f.db.close();
      });
    });
  }

  Widget app(Widget home) => MultiBlocProvider(
    providers: [
      BlocProvider<AuthBloc>.value(value: auth),
      BlocProvider<CustomersBloc>.value(value: bloc),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    ),
  );

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 8; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('list shows what is owed and the Owes chip totals it', (t) async {
    await seed(t);
    await t.pumpWidget(app(CustomersScreen(isWithAppbar: true, debts: debts)));
    await settle(t);
    expect(find.text('1,500'), findsOneWidget);
    expect(find.text('owes'), findsOneWidget);
    await t.tap(find.text('Owes · 1'));
    await settle(t);
    expect(find.text('Customers owe you'), findsOneWidget);
    expect(find.text('Ahmed Hassan'), findsOneWidget);
  });

  testWidgets(
    'opened with only a name, the page reads the whole customer before Edit',
    (t) async {
      await seed(t);
      await t.pumpWidget(
        app(
          CustomerDetailScreen(
            customer: const CustomerData(id: 'c1', name: 'Ahmed Hassan'),
            reader: reader,
            debts: debts,
          ),
        ),
      );
      await settle(t);
      expect(find.text('0912 345 678'), findsOneWidget);
      expect(find.text('Pays monthly'), findsOneWidget);
      expect(find.text('R-00007'), findsOneWidget);
      expect(find.text('New sale for Ahmed'), findsOneWidget);
      expect(find.text('Loyalty points'), findsNothing);

      await t.tap(find.text('Edit'));
      await settle(t);
      await t.enterText(find.byType(EditableText).first, 'Ahmed H');
      await t.pump();
      await t.tap(find.widgetWithText(DsButton, 'Save'));
      await settle(t);
      final c = await t.runAsync(() => reader.customer('c1'));
      expect(c!.name, 'Ahmed H');
      expect(c.phone, '0912345678');
      expect(c.notes, 'Pays monthly');
    },
  );

  testWidgets('leaving a changed form asks first', (t) async {
    await seed(t);
    await t.pumpWidget(
      app(
        CustomerDetailScreen(
          customer: const CustomerData(id: 'c1'),
          reader: reader,
          debts: debts,
        ),
      ),
    );
    await settle(t);
    await t.tap(find.text('Edit'));
    await settle(t);
    await t.enterText(find.byType(EditableText).first, 'Someone else');
    await t.pump();
    await t.tap(find.byType(DsBackButton).last);
    await settle(t);
    expect(find.text('Discard changes?'), findsOneWidget);
    await t.tap(find.text('Keep editing'));
    await settle(t);
    expect(find.text('Someone else'), findsOneWidget);
  });

  testWidgets("New sale never moves another customer's account charge", (
    t,
  ) async {
    await seed(t);
    final pos = PosBloc(useCase: _PosUseCaseMock());
    final nav = NavigationBloc(authBloc: auth);
    addTearDown(() async {
      await pos.close();
      await nav.close();
    });
    pos
      ..add(const PosCustomerSelected(id: 'other', name: 'Omer'))
      ..add(const PosPaymentMethodChanged('credit'));
    await t.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<PosBloc>.value(value: pos),
          BlocProvider<NavigationBloc>.value(value: nav),
        ],
        child: app(
          CustomerDetailScreen(
            customer: const CustomerData(id: 'c1'),
            reader: reader,
            debts: debts,
          ),
        ),
      ),
    );
    await settle(t);
    await t.tap(find.text('New sale for Ahmed'));
    await settle(t);
    expect(pos.state.customerId, 'c1');
    expect(pos.state.paymentMethod, 'cash');
  });
}
