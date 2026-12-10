import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/core/permissions/app_permissions.dart';
import 'package:amana_pos/core/sync/db_change_notifier.dart';
import 'package:amana_pos/features/inventory/data/local/expiry_report_store.dart';
import 'package:amana_pos/features/inventory/presentation/expiry_batches_screen.dart';
import 'package:amana_pos/features/inventory/presentation/widgets/expiry_widgets.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'stock_test_db.dart';

class _Auth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _AuthState extends Mock implements AuthState {}

class _Changes extends Mock implements DbChangeNotifier {}

Future<void> _real(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await t.pump(const Duration(milliseconds: 20));
  }
}

String _soon() {
  final d = DateTime.now().add(const Duration(days: 3));
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

void main() {
  Future<void> pump(WidgetTester t, Map<String, String> arguments) async {
    t.view.physicalSize = const Size(800, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final (odb, db) = (await t.runAsync(() => openStockDb(10)))!;
    addTearDown(db.close);
    await t.runAsync(() async {
      for (final (id, product) in [('a', 'p1'), ('b', 'p2')]) {
        await db.insert('expiry_batches', {
          'id': id,
          'shop_id': 'shop1',
          'product_id': product,
          'expiry_date': _soon(),
          'alert_date': '2000-01-01',
          'quantity': 5,
        });
      }
    });
    final changes = _Changes();
    when(() => changes.changes).thenAnswer((_) => const Stream.empty());
    await getIt.reset();
    getIt.registerSingleton<ExpiryReportStore>(ExpiryReportStore(db: odb));
    getIt.registerSingleton<DbChangeNotifier>(changes);
    addTearDown(getIt.reset);
    final state = _AuthState();
    when(() => state.permissions).thenReturn(
      const AppPermissions(
        businessType: AppBusinessType.shop,
        role: AppUserRole.owner,
      ),
    );
    when(() => state.profile).thenReturn(null);
    final auth = _Auth();
    when(() => auth.state).thenReturn(state);
    await t.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: auth,
        child: MaterialApp(
          theme: AppTheme.withDs(
            AppTheme.light,
            isDark: false,
            isBigFont: false,
          ),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: ExpiryBatchesRoute(arguments: arguments),
        ),
      ),
    );
    await _real(t);
  }

  testWidgets('opens the shop of the notification', (t) async {
    await pump(t, {'shop_id': 'shop1'});
    expect(find.byType(ExpiryBatchTile), findsNWidgets(2));
    expect(find.byType(DsSearchField), findsOneWidget);
    expect(find.text('All batches'), findsWidgets);
  });

  testWidgets('from a product it lists that product only', (t) async {
    await pump(t, {
      'shop_id': 'shop1',
      'product_id': 'p2',
      'product_name': 'Item 0002',
    });
    expect(find.byType(ExpiryBatchTile), findsOneWidget);
    expect(find.byType(DsSearchField), findsNothing);
    expect(find.text('Item 0002'), findsWidgets);
  });
}
