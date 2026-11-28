import 'package:amana_pos/features/sales_history/data/models/sales_report_dto.dart';

/// A week of sales: Friday (index 4) is the best day.
SalesReport weekReport({
  double refundAmount = 3240,
  int refundCount = 6,
  List<double>? net,
  String from = '2026-11-23',
  String to = '2026-11-29',
}) {
  final values = net ?? [6000, 7000, 6500, 8000, 12600, 9000, 7700];
  return SalesReport(
    rangeFrom: from,
    rangeTo: to,
    currency: 'SDG',
    summary: SalesReportSummary(
      grossSalesAmount: 60100,
      netSalesAmount: values.fold(0.0, (a, b) => a + b),
      salesCount: 212,
      averageSaleAmount: 268,
      refundAmount: refundAmount,
      refundCount: refundCount,
    ),
    trend: SalesTrend(
      interval: 'day',
      points: [
        for (var i = 0; i < values.length; i++)
          SalesTrendPoint(
            label: '2026-11-${23 + i}',
            grossAmount: values[i],
            netAmount: values[i],
            salesCount: 20 + i * 5,
          ),
      ],
    ),
    paymentMethods: const [
      PaymentMethodBreakdown(method: 'cash', amount: 35200, count: 130),
      PaymentMethodBreakdown(method: 'bankak', amount: 15300, count: 60),
      PaymentMethodBreakdown(method: 'credit', amount: 6300, count: 22),
    ],
    topProducts: const [
      SalesTopProduct(
        productId: 'p1',
        name: 'Brown sugar 1 kg',
        quantitySold: 312,
        grossAmount: 8420,
      ),
      SalesTopProduct(
        productId: 'p2',
        name: 'Juice 1 L',
        quantitySold: 244,
        grossAmount: 6560,
      ),
      SalesTopProduct(
        productId: 'p3',
        name: 'Tea 100 bags',
        quantitySold: 171,
        grossAmount: 5130,
      ),
      SalesTopProduct(
        productId: 'p4',
        name: 'Rice 5 kg',
        quantitySold: 74,
        grossAmount: 3700,
      ),
    ],
    topCategories: const [
      SalesTopCategory(
        categoryId: 'c1',
        name: 'Groceries',
        quantitySold: 400,
        grossAmount: 20000,
      ),
    ],
    peakHours: [
      for (var h = 0; h < 24; h++)
        PeakHourStat(
          hour: h,
          salesCount: (h == 18 || h == 19) ? 45 : (h >= 8 && h <= 22 ? 8 : 0),
          amount: (h == 18 || h == 19) ? 12000 : (h >= 8 && h <= 22 ? 2000 : 0),
        ),
    ],
    dayOfWeek: [
      for (var d = 1; d <= 7; d++)
        DayOfWeekStat(
          weekday: d,
          salesCount: d == 5 ? 51 : 30,
          amount: d * 1000,
        ),
    ],
  );
}
