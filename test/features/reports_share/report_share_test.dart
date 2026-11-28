import 'dart:typed_data';

import 'package:amana_pos/features/receipt/services/receipt_export.dart';
import 'package:amana_pos/features/reports_share/report_share_doc.dart';
import 'package:amana_pos/features/reports_share/report_share_page.dart';
import 'package:amana_pos/features/reports_share/report_share_sheet.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_state.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/sales_share_doc.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/l10n/app_localizations_ar.dart';
import 'package:amana_pos/l10n/app_localizations_en.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../sales_history/report_fixtures.dart';

ReportShareDoc _doc({bool rtl = false}) => ReportShareDoc(
  businessName: 'Al Noor',
  title: 'Reports',
  rangeLabel: 'Nov 23 – Nov 29, 2026',
  updatedText: 'Updated 14:05',
  isRtl: rtl,
  headlineLabel: 'Net sales this week',
  headlineValue: '56,800',
  headlineUnit: 'SDG',
  deltaText: '+14% vs last week',
  deltaUp: true,
  subLine: '212 sales',
  chart: const ShareChart(
    values: [3, 5, 4, 8, 12, 9, 7],
    marks: [2, 4, 5, 6, 9, 8, 7],
    highlight: 4,
    axisLabels: {0: 'Mon', 3: 'Thu', 6: 'Sun'},
    legend: ['This period', 'Last period'],
  ),
  insights: const ['Friday was your best day, 35% above a usual day.'],
  stacked: const ShareStacked(
    title: 'Where the money came from',
    segments: [
      ShareSegment(label: 'Cash', valueText: '35.2k', fraction: 0.62),
      ShareSegment(label: 'Bankak', valueText: '15.3k', fraction: 0.27),
      ShareSegment(label: 'On account', valueText: '6.3k', fraction: 0.11),
    ],
  ),
  sections: const [
    ShareSection(
      title: 'Best sellers',
      rows: [
        ShareRow(label: 'Brown sugar 1 kg', value: '8,420', fraction: 1),
        ShareRow(label: 'Juice 1 L', value: '6,560', fraction: 0.78),
      ],
    ),
  ],
);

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

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('ar');
  });

  testWidgets('the report page is drawn off screen into a non-empty PNG', (
    t,
  ) async {
    final ctx = await _host(t);
    final r = await t.runAsync(() async {
      final f = renderReceiptWidgetPng(
        ctx,
        ReportSharePage(doc: _doc()),
        width: ReportSharePage.width,
      );
      await t.pump();
      await t.pump();
      return f;
    });
    expect(r!.width, closeTo(ReportSharePage.width, 0.01));
    expect(r.height, greaterThan(300));
    expect(r.png.length, greaterThan(1000));
    expect(String.fromCharCodes(r.png.sublist(1, 4)), 'PNG');
  });

  testWidgets('an Arabic page renders too', (t) async {
    final ctx = await _host(t);
    final r = await t.runAsync(() async {
      final f = renderReceiptWidgetPng(
        ctx,
        ReportSharePage(doc: _doc(rtl: true)),
        width: ReportSharePage.width,
      );
      await t.pump();
      await t.pump();
      return f;
    });
    expect(r!.png.length, greaterThan(1000));
  });

  testWidgets('the PDF is built from the picture', (t) async {
    final ctx = await _host(t);
    final pdf = await t.runAsync(() async {
      final f = renderReceiptWidgetPng(
        ctx,
        ReportSharePage(doc: _doc()),
        width: ReportSharePage.width,
      );
      await t.pump();
      await t.pump();
      final r = await f;
      return buildReceiptPdf(
        r.png,
        widthPx: r.width,
        heightPx: r.height,
        title: 'Reports',
      );
    });
    expect(String.fromCharCodes(pdf!.take(4)), '%PDF');
    expect(pdf.length, greaterThan(1000));
  });

  test('file names are safe and dated', () {
    expect(
      reportFileName('sales report/x', 'png', DateTime(2026, 11, 29, 14, 5)),
      'sales_report_x_20261129_1405.png',
    );
    expect(
      reportFileName('', 'pdf', DateTime(2026, 1, 2, 3, 4)),
      'report_20260102_0304.pdf',
    );
  });

  testWidgets(
    'the share sheet has image and PDF, no print, and shares a file',
    (t) async {
      final shared = <(String, String, int)>[];
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ReportShareView(
              doc: _doc(),
              shareFile:
                  (Uint8List b, String name, String mime, Rect? o) async {
                    shared.add((name, mime, b.length));
                  },
            ),
          ),
        ),
      );
      expect(find.text('Share as image'), findsOneWidget);
      expect(find.text('Share as PDF'), findsOneWidget);
      expect(find.text('Print'), findsNothing);
      await t.runAsync(() async {
        await t.tap(find.text('Share as image'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await t.pump();
        await t.pump();
        await Future<void>.delayed(const Duration(milliseconds: 800));
      });
      await t.pump();
      expect(shared, isNotEmpty);
      expect(shared.single.$1, startsWith('report_'));
      expect(shared.single.$1, endsWith('.png'));
      expect(shared.single.$2, 'image/png');
      expect(shared.single.$3, greaterThan(1000));
    },
  );

  group('the sales page', () {
    final state = SalesReportState(
      status: SalesReportBlocStatus.loaded,
      preset: ReportPreset.thisWeek,
      report: weekReport(),
      previous: weekReport(net: [5000, 6000, 6000, 7000, 9000, 8000, 7000]),
      updatedAt: DateTime(2026, 11, 29, 14, 5),
    );

    test('owner: headline, change vs last week, chart, payments, products', () {
      final d = buildSalesShareDoc(
        state: state,
        tr: AppLocalizationsEn(),
        locale: 'en',
        money: true,
        isRtl: false,
        businessName: 'Al Noor',
      );
      expect(d.businessName, 'Al Noor');
      expect(d.headlineLabel, 'Net sales this week');
      expect(d.headlineValue, '56,800');
      expect(d.headlineUnit, 'SDG');
      expect(d.deltaText, startsWith('+'));
      expect(d.deltaText, endsWith('vs last week'));
      expect(d.chart!.values.length, 7);
      expect(d.chart!.marks, isNotNull);
      expect(d.stacked!.segments.length, 3);
      expect(d.sections.single.rows.first.value, '8,420');
      expect(d.updatedText, 'Updated 14:05');
      expect(d.insights, isNotEmpty);
    });

    test('cashier: counts only, no amounts anywhere', () {
      final d = buildSalesShareDoc(
        state: state,
        tr: AppLocalizationsEn(),
        locale: 'en',
        money: false,
        isRtl: false,
        businessName: 'Al Noor',
      );
      expect(d.headlineUnit, 'sales');
      expect(d.headlineLabel, 'Sales this week');
      expect(d.headlineValue, '212');
      final texts = [
        d.subLine ?? '',
        ...d.insights,
        d.stacked!.title,
        for (final s in d.stacked!.segments) s.valueText,
        for (final s in d.sections)
          for (final r in s.rows) r.value,
      ].join(' ');
      expect(texts.contains('SDG'), isFalse);
      expect(texts.contains('8,420'), isFalse);
      expect(d.stacked!.title, 'How the sales were paid');
      expect(d.sections.single.rows.first.value, '312 sold');
    });

    test('offline stamp says offline; Arabic is Arabic', () {
      final off = buildSalesShareDoc(
        state: state.copyWith(offline: true),
        tr: AppLocalizationsAr(),
        locale: 'ar',
        money: true,
        isRtl: true,
        businessName: '',
      );
      expect(off.updatedText, contains('بدون اتصال'));
      expect(off.isRtl, isTrue);
      expect(off.headlineLabel, contains('صافي المبيعات'));
    });
  });
}
