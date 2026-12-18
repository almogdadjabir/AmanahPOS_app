import 'package:amana_pos/features/returns/data/models/requests/refund_request_dto.dart';
import 'package:amana_pos/features/returns/data/models/responses/refund_response_dto.dart';
import 'package:amana_pos/features/returns/domain/refund_policy.dart';
import 'package:amana_pos/features/returns/domain/usecases/returns_usecase.dart';
import 'package:amana_pos/features/returns/presentation/bloc/returns_bloc.dart';
import 'package:amana_pos/features/sales_history/data/models/sale_history_item.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class _MockUseCase extends Mock implements ReturnsUseCase {}

class _FakeRequest extends Fake implements RefundRequestDto {}

SaleHistoryItem _sale(
  String method, {
  List<SaleHistoryPayment> payments = const [],
}) => SaleHistoryItem(
  id: 's1',
  clientSaleId: 'c1',
  receiptNumber: 'AM-1',
  shopId: null,
  shopName: null,
  customerId: null,
  customerName: null,
  paymentMethod: method,
  total: 810.44,
  itemCount: 1,
  status: SaleHistoryStatus.completed,
  createdAt: DateTime(2026, 12, 10),
  isOfflinePending: false,
  offlineErrorMessage: null,
  payments: payments,
  items: const [
    SaleHistoryLineItem(
      lineId: 'a4',
      productId: 'p1',
      productName: 'A4 paper',
      quantity: 2,
      unitPrice: 405.22,
      subtotal: 810.44,
    ),
  ],
);

void main() {
  late _MockUseCase useCase;

  setUpAll(() => registerFallbackValue(_FakeRequest()));
  setUp(() => useCase = _MockUseCase());

  ReturnsBloc open(SaleHistoryItem s) =>
      ReturnsBloc(useCase: useCase)..add(ReturnsStarted(s));

  void stubOk() =>
      when(
        () => useCase.processRefund(
          saleId: any(named: 'saleId'),
          request: any(named: 'request'),
        ),
      ).thenAnswer(
        (_) async =>
            Right(RefundResponseDto(success: true, refundTotal: '405.22')),
      );

  test('tap selects ONE unit, not the whole line', () async {
    final b = open(_sale('cash'));
    await pumpEventQueue();
    b.add(const ReturnsLineToggled('a4'));
    await pumpEventQueue();
    expect(b.state.selected['a4'], 1);
    await b.close();
  });

  test('credit sale: blocked, submit never reaches the use case', () async {
    stubOk();
    final b = open(_sale('credit'));
    await pumpEventQueue();
    b.add(const ReturnsLineToggled('a4'));
    b.add(const ReturnsSubmitted());
    await pumpEventQueue();
    expect(b.state.plan!.block, RefundBlock.onAccount);
    expect(b.state.effectiveMethod, isNull);
    verifyNever(
      () => useCase.processRefund(
        saleId: any(named: 'saleId'),
        request: any(named: 'request'),
      ),
    );
    await b.close();
  });

  test('split sale: nothing is sent until a method is chosen', () async {
    stubOk();
    final b = open(
      _sale(
        'split',
        payments: const [
          SaleHistoryPayment(method: 'cash', amount: 500),
          SaleHistoryPayment(method: 'bankak', amount: 310.44),
        ],
      ),
    );
    await pumpEventQueue();
    b.add(const ReturnsLineToggled('a4'));
    b.add(const ReturnsSubmitted());
    await pumpEventQueue();
    verifyNever(
      () => useCase.processRefund(
        saleId: any(named: 'saleId'),
        request: any(named: 'request'),
      ),
    );
    b.add(const ReturnsMethodChosen('cash'));
    b.add(const ReturnsSubmitted());
    await pumpEventQueue();
    final sent =
        verify(
              () => useCase.processRefund(
                saleId: 's1',
                request: captureAny(named: 'request'),
              ),
            ).captured.single
            as RefundRequestDto;
    expect(sent.method, 'cash');
    await b.close();
  });

  test('split sale: refund above the chosen part is not sent', () async {
    stubOk();
    final b = open(
      _sale(
        'split',
        payments: const [
          SaleHistoryPayment(method: 'cash', amount: 700),
          SaleHistoryPayment(method: 'bankak', amount: 110.44),
        ],
      ),
    );
    await pumpEventQueue();
    b.add(const ReturnsLineToggled('a4'));
    b.add(const ReturnsMethodChosen('bankak'));
    await pumpEventQueue();
    expect(b.state.exceedsMethodPart, isTrue); // 405.22 > 110.44
    b.add(const ReturnsSubmitted());
    await pumpEventQueue();
    verifyNever(
      () => useCase.processRefund(
        saleId: any(named: 'saleId'),
        request: any(named: 'request'),
      ),
    );
    await b.close();
  });

  test('bankak sale refunds through bankak, never cash', () async {
    stubOk();
    final b = open(_sale('bankak'));
    await pumpEventQueue();
    b.add(const ReturnsLineToggled('a4'));
    b.add(const ReturnsSubmitted());
    await pumpEventQueue();
    final sent =
        verify(
              () => useCase.processRefund(
                saleId: 's1',
                request: captureAny(named: 'request'),
              ),
            ).captured.single
            as RefundRequestDto;
    expect(sent.method, 'bankak');
    await b.close();
  });
}
