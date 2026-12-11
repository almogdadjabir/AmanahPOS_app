import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/features/sales_history/data/models/sale_history_item.dart';
import 'package:amana_pos/features/sales_history/presentation/sale_detail_screen.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bloc_test/bloc_test.dart';
import '../../../support/business_clock_registration.dart';

class _Auth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

// SaleDetailScreen reads the business to decide whether to name the branch.
Widget _withAuth(Widget child) {
  final auth = _Auth();
  whenListen(
    auth,
    const Stream<AuthState>.empty(),
    initialState: AuthState.initial(),
  );
  return BlocProvider<AuthBloc>.value(value: auth, child: child);
}

SaleHistoryItem _sale({
  required SaleHistoryStatus status,
  bool pending = false,
  String? reason,
}) => SaleHistoryItem(
  id: 's1',
  clientSaleId: 'c1',
  receiptNumber: 'AM-1',
  shopId: null,
  shopName: null,
  customerId: null,
  customerName: null,
  paymentMethod: 'cash',
  total: 100,
  itemCount: 1,
  status: status,
  createdAt: DateTime(2026, 11, 15),
  isOfflinePending: pending,
  offlineErrorMessage: reason,
  items: const [],
);

void main() {
  useBusinessClock();
  testWidgets('the open sale follows a sync change without re-entry', (
    t,
  ) async {
    final changes = StreamController<Set<String>>.broadcast(sync: true);
    addTearDown(changes.close);
    var reads = 0;
    SaleHistoryItem? answer;

    await t.pumpWidget(
      _withAuth(
        MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: SaleDetailScreen(
            item: _sale(status: SaleHistoryStatus.pending, pending: true),
            changes: changes.stream,
            reload: (id) async {
              reads++;
              return answer;
            },
          ),
        ),
      ),
    );
    await t.pump();
    expect(find.text('Could not sync this sale.'), findsNothing);

    // Unrelated tables are ignored.
    changes.add({'products'});
    await t.pump(const Duration(milliseconds: 400));
    expect(reads, 0);

    // The engine rejects the sale: the banner appears by itself.
    answer = _sale(
      status: SaleHistoryStatus.failed,
      pending: true,
      reason: 'Your plan limit reached',
    );
    changes.add({'sales', 'outbox'});
    await t.pump(const Duration(milliseconds: 400));
    await t.pump();
    expect(reads, 1);
    expect(
      find.text('Could not sync this sale: Your plan limit reached'),
      findsOneWidget,
    );
  });

  testWidgets('the date shows once, and cancel is not a dock button', (
    t,
  ) async {
    t.view.physicalSize = const Size(800, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      _withAuth(
        MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: SaleDetailScreen(
            item: _sale(status: SaleHistoryStatus.completed),
          ),
        ),
      ),
    );
    await t.pump();

    expect(find.text('Date'), findsNothing);
    expect(find.text('Cancel sale'), findsOneWidget);
    expect(find.widgetWithText(DsButton, 'Cancel sale'), findsNothing);
    expect(find.byIcon(PhosphorIconsRegular.receipt), findsOneWidget);
    expect(find.byIcon(PhosphorIconsRegular.export), findsNothing);
  });
}
