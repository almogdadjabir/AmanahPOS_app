import 'package:amana_pos/features/returns/data/models/requests/refund_request_dto.dart';
import 'package:amana_pos/features/returns/domain/usecases/returns_usecase.dart';
import 'package:amana_pos/features/returns/presentation/return_items_screen.dart';
import 'package:amana_pos/features/sales_history/data/models/sale_history_item.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import '../../../support/business_clock_registration.dart';

class _UseCase extends Mock implements ReturnsUseCase {}

class _FakeRequest extends Fake implements RefundRequestDto {}

final _sale = SaleHistoryItem(
  id: 's1',
  clientSaleId: 'c1',
  receiptNumber: 'AM-1',
  shopId: null,
  shopName: null,
  customerId: null,
  customerName: null,
  paymentMethod: 'cash',
  total: 9000,
  itemCount: 1,
  status: SaleHistoryStatus.completed,
  createdAt: DateTime(2026, 12, 10),
  isOfflinePending: false,
  offlineErrorMessage: null,
  items: const [
    SaleHistoryLineItem(
      lineId: 'meat',
      productId: 'p',
      productName: 'Meat',
      quantity: 2,
      unitPrice: 5000,
      subtotal: 10000,
      unit: 'kg',
    ),
  ],
);

void main() {
  useBusinessClock();
  late _UseCase useCase;

  setUpAll(() => registerFallbackValue(_FakeRequest()));
  setUp(() {
    useCase = _UseCase();
    getIt.registerSingleton<ReturnsUseCase>(useCase);
  });
  tearDown(() => getIt.unregister<ReturnsUseCase>());

  Future<void> pump(WidgetTester t) async {
    t.view.physicalSize = const Size(800, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: ReturnItemsScreen(sale: _sale),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('a ticked line shows what goes back, and kg can be typed', (
    t,
  ) async {
    await pump(t);
    await t.tap(find.text('Meat'));
    await t.pumpAndSettle();

    // 1000 came off the whole sale, so the line gives back 9000, not 10000.
    expect(find.textContaining('−9,000'), findsOneWidget);
    expect(find.textContaining('2 kg'), findsWidgets);

    await t.tap(find.text('2 kg').last);
    await t.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('a reason button fills the note that is sent', (t) async {
    when(
      () => useCase.processRefund(
        saleId: any(named: 'saleId'),
        request: any(named: 'request'),
      ),
    ).thenAnswer((_) async => const Left(null));
    await pump(t);
    await t.tap(find.text('Meat'));
    await t.tap(find.text('Damaged'));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Refund '));
    await t.pumpAndSettle();
    await t.tap(find.text('Refund').last);
    await t.pumpAndSettle();

    final sent =
        verify(
              () => useCase.processRefund(
                saleId: 's1',
                request: captureAny(named: 'request'),
              ),
            ).captured.single
            as RefundRequestDto;
    expect(sent.notes, 'Damaged');
    expect(find.text('Cash drawer'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
  });
}
