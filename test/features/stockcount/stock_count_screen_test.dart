import 'dart:async';

import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/core/permissions/app_permissions.dart';
import 'package:amana_pos/features/inventory/domain/stock_service.dart';
import 'package:amana_pos/features/stockcount/data/stock_count_reader.dart';
import 'package:amana_pos/features/stockcount/presentation/stock_count_screen.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Auth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _AuthState extends Mock implements AuthState {}

class _Reader extends Fake implements StockCountReader {
  _Reader(this.products);

  final List<CountProduct> products;
  Completer<List<CountProduct>>? gate;
  var allCalls = 0;
  Object? failWith;

  @override
  Future<List<CountProduct>> all(String shopId) async {
    allCalls++;
    final g = gate;
    if (g != null) return g.future;
    if (failWith != null) throw failWith!;
    return products;
  }

  @override
  Future<List<CountProduct>> search(
    String query,
    String shopId, {
    int limit = 8,
  }) async => const [];
}

class _Service extends Fake implements StockService {
  var applyCalls = 0;
  final done = Completer<CountOutcome>();

  @override
  Future<CountOutcome> applyCount({
    required String shopId,
    required List<CountLine> lines,
    String reason = 'Stock count',
  }) {
    applyCalls++;
    return done.future;
  }
}

CountProduct _p(int i, {String system = '3'}) => CountProduct(
  id: 'p$i',
  name: 'Product $i',
  barcode: '',
  sku: '',
  tracked: true,
  system: BigInt.parse(system) * BigInt.from(1000),
);

void main() {
  Future<void> pump(
    WidgetTester t, {
    required _Reader reader,
    required _Service service,
  }) async {
    t.view.physicalSize = const Size(800, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final authState = _AuthState();
    when(() => authState.permissions).thenReturn(
      const AppPermissions(
        businessType: AppBusinessType.shop,
        role: AppUserRole.manager,
      ),
    );
    final auth = _Auth();
    when(() => auth.state).thenReturn(authState);
    await t.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: auth,
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('en'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: StockCountScreen(
            shopId: 'shop1',
            reader: reader,
            service: service,
          ),
        ),
      ),
    );
    await t.pump();
  }

  testWidgets('add all: shows progress, ignores a second tap, builds only '
      'the rows on screen', (t) async {
    final reader = _Reader([for (var i = 0; i < 600; i++) _p(i)])
      ..gate = Completer();
    await pump(t, reader: reader, service: _Service());

    await t.tap(find.text('Add all products'));
    await t.pump();
    expect(find.byKey(const ValueKey('count-add-all-loading')), findsOneWidget);
    expect(find.text('Add all products'), findsNothing);
    expect(reader.allCalls, 1);

    reader.gate!.complete(reader.products);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('count-add-all-loading')), findsNothing);
    expect(reader.allCalls, 1);
    // 600 products listed, only a screenful of text fields built (+ search).
    expect(find.byType(TextField).evaluate().length, lessThan(40));
    expect(find.text('Product 0'), findsOneWidget);
  });

  testWidgets('add all failing tells the user instead of staying silent', (
    t,
  ) async {
    final reader = _Reader(const [])..failWith = StateError('db');
    await pump(t, reader: reader, service: _Service());

    await t.tap(find.text('Add all products'));
    await t.pumpAndSettle();

    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.byKey(const ValueKey('count-add-all-loading')), findsNothing);
    expect(find.text('Add all products'), findsOneWidget);
  });

  testWidgets('apply: a second tap while the first is pending cannot apply '
      'twice', (t) async {
    final service = _Service();
    final reader = _Reader([_p(1)]);
    await pump(t, reader: reader, service: service);

    await t.tap(find.text('Add all products'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, '5');
    await t.pump();

    await t.tap(find.text('Apply 1 difference'));
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Apply the count?'), findsOneWidget);
    // Locked from the first tap: the Apply button already shows progress.
    expect(find.byType(CircularProgressIndicator), findsWidgets);

    await t.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Apply 1 difference'),
      ),
    );
    await t.pump(const Duration(milliseconds: 600));
    expect(service.applyCalls, 1);

    // Still pending: nothing more can start it.
    await t.pump(const Duration(milliseconds: 300));
    expect(service.applyCalls, 1);
    service.done.complete(
      CountOutcome(
        changed: 1,
        matched: 0,
        added: BigInt.from(2000),
        taken: BigInt.zero,
      ),
    );
    await t.pumpAndSettle();
  });
}
