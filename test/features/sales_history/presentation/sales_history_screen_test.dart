import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/features/sales_history/data/models/sale_history_item.dart';
import 'package:amana_pos/features/sales_history/domain/usecases/sales_history_usecase.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_history_bloc.dart';
import 'package:amana_pos/features/sales_history/presentation/sales_history_screen.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import '../../../support/business_clock_registration.dart';

class _UseCase extends Mock implements SalesHistoryUseCase {}

class _Auth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

SaleHistoryItem _sale(String ref, DateTime at) => SaleHistoryItem(
  id: ref,
  clientSaleId: ref,
  receiptNumber: ref,
  shopId: null,
  shopName: null,
  customerId: null,
  customerName: null,
  paymentMethod: 'cash',
  total: 10,
  itemCount: 1,
  status: SaleHistoryStatus.completed,
  createdAt: at,
  isOfflinePending: false,
  offlineErrorMessage: null,
  items: const [],
);

void main() {
  late _UseCase useCase;
  late SalesHistoryBloc bloc;

  void stub(Either<String?, SalesHistoryPage> result) => when(
    () => useCase.getSalesPage(
      page: any(named: 'page'),
      pageSize: any(named: 'pageSize'),
      search: any(named: 'search'),
      shopId: any(named: 'shopId'),
      status: any(named: 'status'),
      paymentMethod: any(named: 'paymentMethod'),
      dateFrom: any(named: 'dateFrom'),
      dateTo: any(named: 'dateTo'),
      onlyUnsynced: any(named: 'onlyUnsynced'),
    ),
  ).thenAnswer((_) async => result);

  Future<void> pump(WidgetTester t) async {
    t.view.physicalSize = const Size(800, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final auth = _Auth();
    when(() => auth.state).thenReturn(const AuthState());
    bloc = SalesHistoryBloc(
      clock: BusinessClock(timezone: () => null),
      useCase: useCase,
      changes: const Stream.empty(),
    );
    addTearDown(bloc.close);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>.value(value: auth),
            BlocProvider<SalesHistoryBloc>.value(value: bloc),
          ],
          child: const SalesHistoryScreen(),
        ),
      ),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
  }

  setUp(() => useCase = _UseCase());
  useBusinessClock();

  testWidgets('lists sales grouped by day through lazy slivers', (t) async {
    final now = DateTime.now();
    stub(
      Right(
        SalesHistoryPage(
          items: [
            for (var i = 0; i < 40; i++)
              _sale('R$i', now.subtract(Duration(days: i ~/ 4))),
          ],
          hasMore: false,
          totalCount: 40,
        ),
      ),
    );
    await pump(t);

    expect(find.text('R0'), findsOneWidget);
    // Far rows are not built until scrolled to.
    expect(find.text('R39'), findsNothing);
    await t.dragUntilVisible(
      find.text('R39'),
      find.byType(CustomScrollView),
      const Offset(0, -400),
    );
    expect(find.text('R39'), findsOneWidget);
  });

  testWidgets(
    'a failed load shows the localized error with retry, no raw text',
    (t) async {
      stub(const Left('SqliteException(1): no such table: sales'));
      await pump(t);

      expect(find.textContaining('Sqlite'), findsNothing);
      expect(find.text('Try again'), findsOneWidget);

      stub(
        Right(
          SalesHistoryPage(
            items: [_sale('OK1', DateTime.now())],
            hasMore: false,
          ),
        ),
      );
      await t.tap(find.text('Try again'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 200));
      expect(find.text('OK1'), findsOneWidget);
    },
  );
}
