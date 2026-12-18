import 'package:amana_pos/features/sales_history/data/models/sales_report_dto.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_bloc.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_event.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_state.dart';
import 'package:amana_pos/features/sales_history/presentation/reports_screen.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/sales_sections.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/sales_share_doc.dart';
import 'package:amana_pos/l10n/app_localizations_ar.dart';
import 'package:amana_pos/l10n/app_localizations_en.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../support/business_clock_registration.dart';

/// The Samsung day: sales 2,379.18, returns 5,280, net −2,900.82; cash took
/// 1,079.13 and gave back 5,280; one refund has no method at all.
SalesReport _negativeDay() => SalesReport(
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
  trend: const SalesTrend(interval: 'hour', points: []),
  paymentMethods: const [
    PaymentMethodBreakdown(
      method: 'bankak',
      amount: 594.11,
      count: 1,
      receivedAmount: 594.11,
      refundedAmount: 0,
    ),
    PaymentMethodBreakdown(
      method: 'credit',
      amount: 705.94,
      count: 1,
      receivedAmount: 705.94,
      refundedAmount: 0,
    ),
    PaymentMethodBreakdown(
      method: 'cash',
      amount: -4200.87,
      count: 1,
      receivedAmount: 1079.13,
      refundedAmount: 5280,
    ),
    PaymentMethodBreakdown(
      method: 'unknown',
      amount: -186.74,
      count: 0,
      receivedAmount: 0,
      refundedAmount: 186.74,
    ),
  ],
  topProducts: const [],
  unsoldProducts: const [],
  topCategories: const [],
  peakHours: const [],
  dayOfWeek: const [],
);

class _MockBloc extends MockBloc<SalesReportEvent, SalesReportState>
    implements SalesReportBloc {}

/// The negative day, with a trend, profit, collections and stock to watch.
SalesReport _rich() {
  final d = _negativeDay();
  return SalesReport(
    rangeFrom: d.rangeFrom,
    rangeTo: d.rangeTo,
    currency: d.currency,
    summary: d.summary,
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
    paymentMethods: d.paymentMethods,
    topProducts: const [
      SalesTopProduct(
        productId: 'p1',
        name: 'منتج باسم طويل جدًا جدًا لاختبار الالتفاف في الصف',
        quantitySold: 3,
        grossAmount: 12345678.5,
      ),
    ],
    unsoldProducts: const [],
    topCategories: const [
      SalesTopCategory(
        categoryId: 'c1',
        name: 'مشروبات',
        quantitySold: 4,
        grossAmount: 1500,
        profit: -250.5,
        profitCoverage: 0.4,
      ),
    ],
    returnedProducts: const [
      SalesReturnedProduct(
        productId: 'p1',
        name: 'منتج مرتجع باسم طويل جدًا لاختبار الالتفاف في الصف',
        quantity: 2,
        amount: 5280,
      ),
    ],
    peakHours: const [PeakHourStat(hour: 10, salesCount: 3, amount: 2379.18)],
    dayOfWeek: const [],
    profit: const SalesProfit(
      costedSales: 1000,
      costOfGoods: 600,
      coverage: 0.84,
    ),
    collections: const SalesCollections(
      repayments: 500,
      repaymentCount: 2,
      writeOffs: 100,
      owedNow: 5077522.51,
      debtorCount: 4,
    ),
    stockWatch: const SalesStockWatch(
      needsAttention: 3,
      outOfStock: 1,
      negative: 1,
    ),
  );
}

void main() {
  useBusinessClock();
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('ar');
  });

  group('shared document of a negative day', () {
    final state = SalesReportState(
      status: SalesReportBlocStatus.loaded,
      preset: ReportPreset.today,
      report: _negativeDay(),
      updatedAt: DateTime(2026, 11, 29, 14, 5),
    );

    test('owner: explains the loss and keeps every bar part positive', () {
      for (final tr in [AppLocalizationsEn(), AppLocalizationsAr()]) {
        final d = buildSalesShareDoc(
          state: state,
          tr: tr,
          locale: tr.localeName,
          money: true,
          isRtl: tr.localeName == 'ar',
          businessName: 'Al Noor',
        );
        expect(d.headlineValue, startsWith('-'));
        expect(d.subLine, contains('2,900.82'));
        expect(d.stacked!.segments.every((s) => s.fraction >= 0), isTrue);
        final sum = d.stacked!.segments.fold<double>(
          0,
          (a, s) => a + s.fraction,
        );
        expect(sum, closeTo(1, 1e-9));
        expect(
          d.sections.first.rows.any((r) => r.value.contains('4,200.87')),
          isTrue,
        );
        expect(
          d.stacked!.segments.every((s) => s.label.trim().isNotEmpty),
          isTrue,
        );
      }
    });

    test('cashier: no refund amounts leak into the document', () {
      final d = buildSalesShareDoc(
        state: state,
        tr: AppLocalizationsEn(),
        locale: 'en',
        money: false,
        isRtl: false,
        businessName: 'Al Noor',
      );
      final all = [
        d.subLine ?? '',
        d.headlineValue ?? '',
        ...d.insights,
        for (final s in d.stacked!.segments) s.valueText,
        for (final s in d.sections)
          for (final r in s.rows) '${r.label} ${r.value}',
      ].join(' ');
      expect(all.contains('5,280'), isFalse);
      expect(all.contains('4,200'), isFalse);
      expect(all.contains('2,900'), isFalse);
    });
  });

  for (final locale in ['en', 'ar']) {
    testWidgets('negative day reads clearly ($locale)', (t) async {
      t.view.physicalSize = const Size(800, 3000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          locale: Locale(locale),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: SalesPaymentsCard(report: _negativeDay(), money: true),
            ),
          ),
        ),
      );
      await t.pump();
      final tr = await AppLocalizations.delegate.load(Locale(locale));

      // The cash negative is explained, not shown as 0%.
      expect(find.textContaining('4,200.87'), findsWidgets);
      expect(find.textContaining('5,280'), findsWidgets);
      expect(find.textContaining('1,079.13'), findsWidgets);
      // A refund with no method gets the fallback label, never an empty one.
      expect(find.text(tr.rpPayNotRecorded), findsWidgets);
      // Why the day is negative.
      expect(find.textContaining('2,900.82'), findsWidgets);
      expect(t.takeException(), isNull);
    });
  }

  for (final cfg in [
    ('en', 1.0, 320.0, false),
    ('ar', 1.0, 320.0, false),
    ('ar', 2.0, 320.0, false),
    ('en', 2.0, 360.0, true),
    ('ar', 1.3, 412.0, true),
    ('en', 1.0, 412.0, false),
    ('en', 1.0, 412.0, true),
    ('ar', 1.0, 412.0, true),
  ]) {
    testWidgets(
      'whole screen: ${cfg.$1} x${cfg.$2} @${cfg.$3}${cfg.$4 ? ' dark' : ''}',
      (t) async {
        t.view.physicalSize = Size(cfg.$3, 9000);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final bloc = _MockBloc();
        whenListen(
          bloc,
          const Stream<SalesReportState>.empty(),
          initialState: SalesReportState(
            status: SalesReportBlocStatus.loaded,
            preset: ReportPreset.today,
            report: _rich(),
            updatedAt: DateTime(2026, 11, 29, 14, 5),
          ),
        );
        await t.pumpWidget(
          MaterialApp(
            theme: cfg.$4 ? AppTheme.dark : AppTheme.light,
            locale: Locale(cfg.$1),
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(cfg.$2)),
              child: child!,
            ),
            home: BlocProvider<SalesReportBloc>.value(
              value: bloc,
              child: const ReportsScreen(showMoney: true),
            ),
          ),
        );
        await t.pump(const Duration(milliseconds: 50));
        // No overflow, and the big amount is whole, not cut.
        expect(t.takeException(), isNull);
        expect(find.textContaining('5,077,522.51'), findsWidgets);
        expect(find.textContaining('2,900.82'), findsWidgets);
        // The returns and the loss-making category are on screen too.
        expect(find.textContaining('250.5'), findsWidgets);
      },
    );
  }
}
