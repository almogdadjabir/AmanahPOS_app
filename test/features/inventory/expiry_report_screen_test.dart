import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/features/inventory/data/local/expiry_report_store.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/expiry_report_cubit.dart';
import 'package:amana_pos/features/inventory/presentation/expiry_report_screen.dart';
import 'package:amana_pos/features/inventory/presentation/widgets/expiry_chart.dart';
import 'package:amana_pos/features/reports_share/widgets/report_widgets.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'stock_test_db.dart';

final _today = DateTime(2026, 6, 15);

String _day(int plus) {
  final d = DateTime(_today.year, _today.month, _today.day + plus);
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

Future<void> _real(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await t.pump(const Duration(milliseconds: 20));
  }
}

void main() {
  Future<ExpiryReportCubit> pump(
    WidgetTester t, {
    required bool showCost,
    String locale = 'en',
    double textScale = 1,
  }) async {
    t.view.physicalSize = const Size(800, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final (odb, db) = (await t.runAsync(() => openStockDb(10)))!;
    addTearDown(db.close);
    await t.runAsync(() async {
      for (final (id, plus, qty) in [('a', -2, 4), ('b', 2, 6), ('c', 12, 3)]) {
        await db.insert('expiry_batches', {
          'id': id,
          'shop_id': 'shop1',
          'product_id': 'p1',
          'expiry_date': _day(plus),
          'alert_date': _day(plus - 7),
          'quantity': qty,
        });
      }
      await db.update(
        'products',
        {'cost_price': 10},
        where: 'id = ?',
        whereArgs: ['p1'],
      );
    });
    final store = ExpiryReportStore(db: odb, clock: () => _today);
    final cubit = ExpiryReportCubit(
      store: store,
      shopId: 'shop1',
      byCost: showCost,
    );
    addTearDown(cubit.close);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.withDs(AppTheme.light, isDark: false, isBigFont: false),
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
        home: ExpiryReportScreen(
          shopId: 'shop1',
          showCost: showCost,
          currency: 'SDG',
          cubit: cubit,
          clock: () => _today,
        ),
      ),
    );
    await _real(t);
    return cubit;
  }

  testWidgets('owner sees costs, the chart and the tips', (t) async {
    await pump(t, showCost: true);
    expect(find.text('Expiry'), findsOneWidget);
    expect(find.byType(ExpiryChartView), findsOneWidget);
    expect(find.textContaining('SDG', findRichText: true), findsWidgets);
    expect(find.text('Do first'), findsOneWidget);
    expect(
      find.textContaining('Remove 1 expired batch', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('cashier sees units and days, no cost values', (t) async {
    await pump(t, showCost: false);
    expect(find.textContaining('SDG', findRichText: true), findsNothing);
    expect(find.textContaining('at cost', findRichText: true), findsNothing);
    expect(find.textContaining('units', findRichText: true), findsWidgets);
  });

  testWidgets('scrubbing the chart selects a bar and clears on release', (
    t,
  ) async {
    final cubit = await pump(t, showCost: true);
    final rect = t.getRect(find.byType(ExpiryChartView));
    final g = await t.startGesture(
      Offset(rect.left + rect.width * 0.4, rect.center.dy),
    );
    await t.pump();
    expect(cubit.state.scrub, isNotNull);
    await g.moveBy(const Offset(40, 0));
    await t.pump();
    await g.up();
    await t.pump();
    expect(cubit.state.scrub, isNull);
  });

  testWidgets('Arabic at a large text size lays out without overflow', (
    t,
  ) async {
    await pump(t, showCost: true, locale: 'ar', textScale: 2);
    expect(find.text('الصلاحية'), findsWidgets);
    expect(t.takeException(), isNull);
  });

  testWidgets('Share opens the report share sheet', (t) async {
    await pump(t, showCost: true);
    await t.tap(find.byType(ReportShareButton));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    await t.pumpAndSettle();
    expect(find.text('Share report'), findsOneWidget);
    expect(find.text('Share as image'), findsOneWidget);
    expect(find.text('Share as PDF'), findsOneWidget);
  });

  testWidgets('no large icons; one list of actions and one row to all', (
    t,
  ) async {
    final cubit = await pump(t, showCost: true);
    expect(find.byType(DsBeautifulIcon), findsNothing);
    expect(find.text('Do first'), findsOneWidget);
    expect(find.text('Will it sell in time?'), findsNothing);
    expect(find.text('Before they are sold by mistake'), findsOneWidget);
    expect(find.text('All batches'), findsOneWidget);
    final row = find.ancestor(
      of: find.text('All batches'),
      matching: find.byType(DsListItem),
    );
    expect(
      find.descendant(of: row, matching: find.text('${cubit.counts.all}')),
      findsOneWidget,
    );
    // The range control comes before the chart.
    expect(
      t.getRect(find.byType(DsSegmentedControl)).bottom,
      lessThan(t.getRect(find.byType(ExpiryChartView)).top),
    );
  });

  testWidgets('scrubbing changes the number and keeps the card still', (
    t,
  ) async {
    await pump(t, showCost: true);
    final card = find.ancestor(
      of: find.byType(ExpiryChartView),
      matching: find.byType(DsSurface),
    );
    final before = t.getRect(card);
    final total = t.widget<DsAmount>(find.byType(DsAmount)).value;
    final rect = t.getRect(find.byType(ExpiryChartView));
    final g = await t.startGesture(
      Offset(rect.left + rect.width * 0.02, rect.center.dy),
    );
    await t.pump();
    expect(t.widget<DsAmount>(find.byType(DsAmount)).value, isNot(total));
    expect(find.textContaining('Earlier ·'), findsOneWidget);
    expect(t.getRect(card), before);
    await g.up();
    await t.pump();
    expect(t.widget<DsAmount>(find.byType(DsAmount)).value, total);
  });
}
