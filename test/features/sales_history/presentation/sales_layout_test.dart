import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/features/sales_history/data/models/sale_history_item.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_history_bloc.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_detail/sale_detail_parts.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sales_filter_bar.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/business_clock_registration.dart';

Future<void> _pump(WidgetTester t, Widget child) async {
  t.view.physicalSize = const Size(360, 700);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: Scaffold(body: Column(children: [child])),
    ),
  );
}

void main() {
  useBusinessClock();

  SalesFilterBar bar({int unsynced = 0, String? payment}) => SalesFilterBar(
    filters: SalesHistoryFilters(payment: payment),
    unsyncedCount: unsynced,
    showUnsynced: true,
    onDate: () {},
    onPayment: () {},
    onStatus: () {},
    onUnsynced: () {},
    onClearDate: () {},
    onClearPayment: () {},
    onClearStatus: () {},
  );

  testWidgets('every filter chip is one size and its label uncut', (t) async {
    await _pump(t, bar(unsynced: 3, payment: 'cash'));
    final space = t.element(find.byType(SalesFilterBar)).ds.space;

    for (final chip in find.byType(DsChip, skipOffstage: false).evaluate()) {
      expect(chip.size!.height, closeTo(space(36), 0.5));
    }
    for (final label in ['Not synced · 3', 'Cash']) {
      final text = find.text(label);
      expect(t.getSize(text).height, lessThan(space(36)), reason: label);
    }
    // It leads the row, so it is never the one cut by the screen edge.
    expect(t.getRect(find.text('Not synced · 3')).right, lessThan(360));
  });

  testWidgets('"Not synced" shows only when something is waiting', (t) async {
    await _pump(t, bar());
    expect(find.textContaining('Not synced'), findsNothing);
  });

  testWidgets('a long return reference does not overflow', (t) async {
    await _pump(
      t,
      SaleRefundsCard(
        sale: SaleHistoryItem(
          id: 's',
          clientSaleId: 's',
          receiptNumber: 'R',
          shopId: null,
          shopName: null,
          customerId: null,
          customerName: null,
          paymentMethod: 'cash',
          total: 1250000,
          itemCount: 1,
          status: SaleHistoryStatus.partialRefund,
          createdAt: DateTime.utc(2026, 12, 10),
          isOfflinePending: false,
          offlineErrorMessage: null,
          items: const [],
          refunds: [
            SaleHistoryRefund(
              reference: '3f2a9c1e-8b7d-4e21-9a55-0c6f1d2e3a4b',
              total: 1250000,
              createdAt: DateTime.utc(2026, 12, 10, 9),
              syncState: 'pending',
              method: 'cash',
            ),
          ],
        ),
      ),
    );
    expect(t.takeException(), isNull);
    expect(find.textContaining('1,250,000'), findsOneWidget);
  });
}
