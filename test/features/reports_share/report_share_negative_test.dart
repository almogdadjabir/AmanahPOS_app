import 'package:amana_pos/features/receipt/services/receipt_export.dart';
import 'package:amana_pos/features/reports_share/report_share_page.dart';
import 'package:amana_pos/features/sales_history/data/models/sales_report_dto.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_state.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/sales_share_doc.dart';
import 'package:amana_pos/l10n/app_localizations_ar.dart';
import 'package:amana_pos/l10n/app_localizations_en.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

Future<BuildContext> _host(WidgetTester t) async {
  late BuildContext ctx;
  await t.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (c) {
          ctx = c;
          return const SizedBox();
        },
      ),
    ),
  );
  return ctx;
}

SalesReport _neg() => SalesReport(
  rangeFrom: '2026-11-29',
  rangeTo: '2026-11-29',
  currency: 'SDG',
  summary: const SalesReportSummary(
    grossSalesAmount: 2379.18,
    netSalesAmount: -2900.82,
    salesCount: 3,
    averageSaleAmount: 793.06,
    refundAmount: 5280,
    refundCount: 1,
  ),
  trend: const SalesTrend(
    interval: 'hour',
    points: [
      SalesTrendPoint(
        label: '10:00',
        grossAmount: 2379.18,
        netAmount: 2379.18,
        salesCount: 3,
      ),
      SalesTrendPoint(
        label: '15:00',
        grossAmount: 0,
        netAmount: -5280,
        salesCount: 0,
      ),
    ],
  ),
  paymentMethods: const [
    PaymentMethodBreakdown(
      method: 'bankak',
      amount: 594.11,
      count: 1,
      receivedAmount: 594.11,
      refundedAmount: 0,
    ),
    PaymentMethodBreakdown(
      method: 'cash',
      amount: -4200.87,
      count: 1,
      receivedAmount: 1079.13,
      refundedAmount: 5280,
    ),
  ],
  topProducts: const [],
  topCategories: const [],
  peakHours: const [],
  dayOfWeek: const [],
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('ar');
  });
  for (final loc in ['en', 'ar']) {
    testWidgets('negative day with a refunded method exports cleanly ($loc)', (
      t,
    ) async {
      final ctx = await _host(t);
      final tr = loc == 'ar' ? AppLocalizationsAr() : AppLocalizationsEn();
      final state = SalesReportState(
        status: SalesReportBlocStatus.loaded,
        preset: ReportPreset.today,
        report: _neg(),
        updatedAt: DateTime(2026, 11, 29, 14, 5),
      );
      final doc = buildSalesShareDoc(
        state: state,
        tr: tr,
        locale: loc,
        money: true,
        isRtl: loc == 'ar',
        businessName: 'Al Noor',
      );
      final r = await t.runAsync(() async {
        final f = renderReceiptWidgetPng(
          ctx,
          ReportSharePage(doc: doc),
          width: ReportSharePage.width,
        );
        await t.pump();
        await t.pump();
        return f;
      });
      // A negative day with a refunded method draws without any overflow
      // (an overflow fails the test) into a real PNG.
      expect(r!.png.length, greaterThan(1000));
    });
  }
}
