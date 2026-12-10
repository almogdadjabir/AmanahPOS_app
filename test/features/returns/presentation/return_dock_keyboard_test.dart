import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/features/returns/domain/usecases/returns_usecase.dart';
import 'package:amana_pos/features/returns/presentation/return_items_screen.dart';
import 'package:amana_pos/features/sales_history/data/models/sale_history_item.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../../../support/business_clock_registration.dart';

class _UseCase extends Mock implements ReturnsUseCase {}

final _sale = SaleHistoryItem(
  id: 's',
  clientSaleId: 's',
  receiptNumber: 'R',
  shopId: null,
  shopName: null,
  customerId: null,
  customerName: null,
  paymentMethod: 'cash',
  total: 40,
  itemCount: 4,
  status: SaleHistoryStatus.completed,
  createdAt: DateTime(2026, 12, 10),
  isOfflinePending: false,
  offlineErrorMessage: null,
  items: [
    for (final n in ['a', 'b', 'c', 'd'])
      SaleHistoryLineItem(
        lineId: n,
        productId: n,
        productName: n,
        quantity: 1,
        unitPrice: 10,
        subtotal: 10,
      ),
  ],
);

void main() {
  useBusinessClock();
  setUp(() => getIt.registerSingleton<ReturnsUseCase>(_UseCase()));
  tearDown(() => getIt.unregister<ReturnsUseCase>());

  testWidgets('the reason field stays above the dock with the keyboard up', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: ReturnItemsScreen(sale: _sale),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('a'));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.text('Other'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await t.tap(find.text('Other'));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.byType(TextField),
      60,
      scrollable: find.byType(Scrollable).first,
    );
    await t.showKeyboard(find.byType(TextField));
    t.view.viewInsets = const FakeViewPadding(bottom: 300);
    await t.pumpAndSettle();

    expect(
      t.getRect(find.byType(TextField)).bottom,
      lessThanOrEqualTo(t.getRect(find.byType(DsDock)).top),
    );
  });
}
