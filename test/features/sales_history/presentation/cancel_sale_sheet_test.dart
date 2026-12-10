import 'dart:async';

import 'package:amana_pos/features/sales_history/domain/cancel_sale_service.dart';
import 'package:amana_pos/features/sales_history/presentation/cancel_sale_sheet.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Service extends Mock implements CancelSaleService {}

void main() {
  testWidgets('cannot be tapped away while the sale is being cancelled', (
    t,
  ) async {
    final service = _Service();
    final done = Completer<CancelOutcome>();
    when(
      () => service.cancel(
        saleId: any(named: 'saleId'),
        reason: any(named: 'reason'),
      ),
    ).thenAnswer((_) => done.future);
    bool? result;
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await showCancelSaleSheet(
              context,
              service: service,
              saleId: 's1',
              receipt: 'R-1',
              amount: '10',
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.tap(find.text('Cancel sale'));
    await t.pump();
    await t.tapAt(const Offset(10, 10));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Cancel this sale?'), findsOneWidget);

    done.complete(CancelOutcome.done);
    await t.pumpAndSettle();
    expect(result, isTrue);
  });
}
