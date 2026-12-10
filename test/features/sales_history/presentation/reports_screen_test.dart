import 'package:amana_pos/features/reports_share/widgets/report_widgets.dart';
import 'package:amana_pos/features/reports_share/widgets/scrub_bar_chart.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_bloc.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_event.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_state.dart';
import 'package:amana_pos/features/sales_history/presentation/reports_screen.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../report_fixtures.dart';

class _MockBloc extends MockBloc<SalesReportEvent, SalesReportState>
    implements SalesReportBloc {}

SalesReportState _state({
  bool offline = false,
  bool withPrevious = true,
  SalesReportBlocStatus status = SalesReportBlocStatus.loaded,
}) => SalesReportState(
  status: status,
  preset: ReportPreset.thisWeek,
  report: weekReport(),
  previous: withPrevious
      ? weekReport(
          net: [5000, 6000, 6000, 7000, 9000, 8000, 7000],
          refundAmount: 1500,
          refundCount: 3,
        )
      : null,
  updatedAt: DateTime(2026, 11, 29, 14, 5),
  offline: offline,
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('ar');
  });

  Future<_MockBloc> pump(
    WidgetTester t,
    SalesReportState state, {
    required bool money,
    String locale = 'en',
    double textScale = 1,
  }) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final bloc = _MockBloc();
    whenListen(
      bloc,
      const Stream<SalesReportState>.empty(),
      initialState: state,
    );
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: Locale(locale),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: BlocProvider<SalesReportBloc>.value(
          value: bloc,
          child: ReportsScreen(showMoney: money),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 50));
    return bloc;
  }

  testWidgets('owner: sentence, number, change pill, insights, payments', (
    t,
  ) async {
    await pump(t, _state(), money: true);
    // DsPage.tab keeps an invisible copy of the title in its nav bar until
    // the body scrolls past the large title, so this can legitimately
    // match twice.
    expect(find.text('Reports'), findsAtLeastNWidgets(1));
    expect(find.text('Net sales this week'), findsOneWidget);
    expect(find.textContaining('56,800', findRichText: true), findsWidgets);
    expect(find.text('vs last week'), findsOneWidget);
    expect(find.text('What stood out'), findsOneWidget);
    expect(
      find.textContaining('Friday was your best day', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('The money'), findsOneWidget);
    expect(find.text('How customers paid'), findsOneWidget);
    expect(find.text('Best sellers'), findsOneWidget);
    expect(find.text('Brown sugar 1 kg'), findsOneWidget);
    expect(find.text('See all 4 products'), findsOneWidget);
    expect(find.byType(ScrubBarChart), findsWidgets);
    expect(find.text('Week'), findsOneWidget); // segment
    expect(t.takeException(), isNull);
  });

  testWidgets('no previous period: no change pill, screen still fine', (
    t,
  ) async {
    await pump(t, _state(withPrevious: false), money: true);
    expect(find.text('vs last week'), findsNothing);
    expect(find.text('Net sales this week'), findsOneWidget);
  });

  testWidgets('touching a bar changes the sentence and the number', (t) async {
    await pump(t, _state(), money: true);
    final chart = find.byType(ScrubBarChart).first;
    final box = t.getRect(chart);
    // The 5th of 7 bars (Friday, 12,600).
    final g = await t.startGesture(
      Offset(box.left + box.width * (4.5 / 7), box.center.dy),
    );
    await t.pump();
    expect(find.textContaining('12,600', findRichText: true), findsWidgets);
    expect(find.text('Net sales this week'), findsNothing);
    expect(find.text('vs last week'), findsNothing);
    await g.up();
    await t.pump();
    expect(find.text('Net sales this week'), findsOneWidget);
  });

  testWidgets('cashier: counts and quantities only, no money', (t) async {
    await pump(t, _state(), money: false);
    expect(find.text('Sales this week'), findsOneWidget);
    expect(find.textContaining('SDG', findRichText: true), findsNothing);
    expect(find.textContaining('56,800', findRichText: true), findsNothing);
    expect(find.text('How the sales were paid'), findsOneWidget);
    expect(find.text('Brown sugar 1 kg'), findsOneWidget);
    expect(find.text('8,420'), findsNothing);
    expect(find.text('312'), findsOneWidget);
    expect(find.textContaining('3,240', findRichText: true), findsNothing);
  });

  testWidgets('Arabic at text scale 2.0 lays out without overflow', (t) async {
    await pump(t, _state(), money: true, locale: 'ar', textScale: 2);
    // DsPage.tab keeps an invisible copy of the title in its nav bar until
    // the body scrolls past the large title, so this can legitimately
    // match twice.
    expect(find.text('التقارير'), findsAtLeastNWidgets(1));
    expect(
      find.textContaining('صافي المبيعات', findRichText: true),
      findsOneWidget,
    );
    expect(t.takeException(), isNull);
  });

  testWidgets('English at text scale 2.0 lays out without overflow', (t) async {
    await pump(t, _state(), money: true, textScale: 2);
    expect(t.takeException(), isNull);
  });

  testWidgets('offline: shows the cached report, marked offline, no error', (
    t,
  ) async {
    await pump(t, _state(offline: true), money: true);
    expect(find.text('Updated 14:05, offline'), findsWidgets);
    expect(find.text('Could not load the report'), findsNothing);
    expect(find.text('Net sales this week'), findsOneWidget);
  });

  testWidgets('failure without a copy shows the error card', (t) async {
    await pump(
      t,
      const SalesReportState(status: SalesReportBlocStatus.failure),
      money: true,
    );
    expect(find.text('Could not load the report'), findsOneWidget);
  });

  testWidgets('See all products opens the list; slow movers reorder', (
    t,
  ) async {
    await pump(t, _state(), money: true);
    await t.ensureVisible(find.text('See all 4 products'));
    await t.tap(find.text('See all 4 products'));
    await t.pumpAndSettle();
    // DsPage.tab keeps an invisible copy of the title in its nav bar until
    // the body scrolls past the large title, so this can legitimately
    // match twice.
    expect(find.text('All products'), findsAtLeastNWidgets(1));
    expect(find.text('By value'), findsOneWidget);
    expect(find.text('Slow movers'), findsOneWidget);
    // First row by value: Brown sugar. Slow movers: Rice 5 kg first.
    double y(String s) => t.getTopLeft(find.text(s)).dy;
    expect(y('Brown sugar 1 kg') < y('Rice 5 kg'), isTrue);
    await t.tap(find.text('Slow movers'));
    await t.pumpAndSettle();
    expect(y('Rice 5 kg') < y('Brown sugar 1 kg'), isTrue);
    expect(find.textContaining('lowest sellers'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'juice');
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Juice 1 L'), findsOneWidget);
    expect(find.text('Rice 5 kg'), findsNothing);
  });

  testWidgets('Share opens the same sheet as the receipt', (t) async {
    await pump(t, _state(), money: true);
    await t.tap(find.byIcon(PhosphorIconsRegular.export));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    await t.pumpAndSettle();
    expect(find.text('Share report'), findsOneWidget);
    expect(find.text('Share as image'), findsOneWidget);
    expect(find.text('Share as PDF'), findsOneWidget);
    expect(find.text('Print'), findsNothing);
  });

  testWidgets('Share is off while nothing is loaded', (t) async {
    await pump(t, const SalesReportState(), money: true);
    final w = t.widget<ReportShareButton>(find.byType(ReportShareButton));
    expect(w.onTap, isNull);
  });
}
