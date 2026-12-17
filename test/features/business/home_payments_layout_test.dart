import 'package:amana_pos/features/business/presentation/widgets/home/home_payments_card.dart';
import 'package:amana_pos/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

const _today = TodaySalesSummary(
  date: '2026-12-17',
  grossSalesAmount: 1597,
  netSalesAmount: 1597,
  salesCount: 5,
  averageSaleAmount: 319,
  refundAmount: 0,
  refundCount: 0,
  cashAmount: 1351,
  bankakAmount: 246,
  paymentBreakdown: [
    PaymentBreakdownItem(method: 'cash', amount: 1351, count: 4),
    PaymentBreakdownItem(method: 'bankak', amount: 246, count: 1),
  ],
);

void main() {
  for (final locale in ['en', 'ar']) {
    testWidgets('the % sits right beside its amount ($locale)', (t) async {
      t.view.physicalSize = const Size(412, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          locale: Locale(locale),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: HomePaymentsCard(today: _today)),
        ),
      );
      await t.pump();
      final amount = t.getRect(find.text('1,351'));
      final percent = t.getRect(find.text('85%'));
      final gap = locale == 'ar'
          ? amount.left - percent.right
          : percent.left - amount.right;
      expect(gap, inInclusiveRange(0, 24), reason: 'gap was $gap');
    });
  }
}
