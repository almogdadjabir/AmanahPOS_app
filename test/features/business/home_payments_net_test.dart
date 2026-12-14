import 'package:amana_pos/features/business/presentation/widgets/home/home_payments_card.dart';
import 'package:amana_pos/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:flutter_test/flutter_test.dart';

TodaySalesSummary _today({
  required double cash,
  required double bankak,
  double refundCash = 0,
  double refundBankak = 0,
}) => TodaySalesSummary(
  date: '2026-11-16',
  grossSalesAmount: cash + bankak,
  netSalesAmount: cash + bankak - refundCash - refundBankak,
  salesCount: 2,
  averageSaleAmount: 0,
  refundAmount: refundCash + refundBankak,
  refundCount: 1,
  cashAmount: cash,
  bankakAmount: bankak,
  refundCashAmount: refundCash,
  refundBankakAmount: refundBankak,
  paymentBreakdown: [
    PaymentBreakdownItem(method: 'cash', amount: cash, count: 1),
    PaymentBreakdownItem(method: 'bankak', amount: bankak, count: 1),
  ],
);

void main() {
  test('returns come off the method they were paid back through', () {
    final rows = homeNetPayments(
      _today(cash: 600, bankak: 400, refundCash: 300, refundBankak: 200),
    );
    expect(rows.map((r) => (r.method, r.amount)), [
      ('cash', 300.0),
      ('bankak', 200.0),
    ]);
    expect(rows.fold<double>(0, (a, r) => a + r.amount), 500);
  });

  test('a return larger than what the method took today gets no share', () {
    final rows = homeNetPayments(_today(cash: 100, bankak: 0, refundCash: 250));
    expect(rows.first.amount, -150.0);
    expect(homePaymentPercents(rows.map((r) => r.amount).toList()), [0, 0]);
  });
}
