import 'dart:async';

import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/core/permissions/app_permissions.dart';
import 'package:amana_pos/features/inventory/domain/stock_service.dart';
import 'package:amana_pos/features/inventory/data/local/stock_list_store.dart';
import 'package:amana_pos/features/stockcount/presentation/stock_count_screen.dart';
import 'package:amana_pos/features/reports_share/widgets/report_widgets.dart';
import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../inventory/stock_test_db.dart';
import '../../support/business_clock_registration.dart';

class _Auth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _AuthState extends Mock implements AuthState {}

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

Future<void> _real(WidgetTester t, [int ms = 20]) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
    await t.pump(const Duration(milliseconds: 20));
  }
}

void main() {
  useBusinessClock();
  Future<void> pump(
    WidgetTester t, {
    required _Service service,
    int products = 300,
    Size size = const Size(800, 1600),
    Locale locale = const Locale('en'),
    ThemeData? theme,
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final (odb, db) = (await t.runAsync(() => openStockDb(products)))!;
    addTearDown(db.close);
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
          theme: theme ?? AppTheme.light,
          locale: locale,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: StockCountScreen(
            shopId: 'shop1',
            store: StockListStore(db: odb),
            service: service,
          ),
        ),
      ),
    );
    await _real(t);
  }

  testWidgets('lists products lazily and searches the whole catalog', (
    t,
  ) async {
    await pump(t, service: _Service(), products: 2000);
    expect(find.text('Item 0001'), findsOneWidget);
    expect(find.byType(TextField).evaluate().length, lessThan(30));
    await t.enterText(find.byType(TextField).first, 'Item 1999');
    await t.pump(const Duration(milliseconds: 400));
    await _real(t);
    expect(find.text('Item 1999'), findsWidgets);
    expect(find.text('Item 0001'), findsNothing);
  });

  testWidgets('filters: counted, not counted and different', (t) async {
    await pump(t, service: _Service());
    // Item 0001 has 50 in stock: count 50 (matches) and Item 0002 as 49.
    final fields = find.byType(TextField);
    await t.enterText(fields.at(1), '50');
    await t.pump();
    await t.enterText(fields.at(2), '49');
    await t.pump();
    // The chip labels append a "· N" count once any item matches a filter
    // (e.g. "Different · 1"), so match on the stem rather than the exact
    // label; the chip row also scrolls horizontally, so bring each chip
    // into view before tapping it.
    await t.ensureVisible(find.textContaining('Different').first);
    await t.tap(find.textContaining('Different').first);
    await _real(t);
    expect(find.text('Item 0002'), findsOneWidget);
    expect(find.text('Item 0001'), findsNothing);
    await t.ensureVisible(find.textContaining('Counted').first);
    await t.tap(find.textContaining('Counted').first);
    await _real(t);
    expect(find.text('Item 0001'), findsOneWidget);
    expect(find.text('Item 0002'), findsOneWidget);
    await t.ensureVisible(find.textContaining('Not counted').first);
    await t.tap(find.textContaining('Not counted').first);
    await _real(t);
    expect(find.text('Item 0001'), findsNothing);
    expect(find.text('Item 0003'), findsOneWidget);
  });

  testWidgets('apply: a second tap while the first is pending cannot apply '
      'twice', (t) async {
    final service = _Service();
    await pump(t, service: service);
    await t.enterText(find.byType(TextField).at(1), '5');
    await t.pump();

    await t.tap(find.text('Apply 1 difference'));
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Apply the count?'), findsOneWidget);
    expect(find.byType(DsSpinner), findsWidgets);

    await t.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Apply 1 difference'),
      ),
    );
    await t.pump(const Duration(milliseconds: 600));
    expect(service.applyCalls, 1);

    await t.pump(const Duration(milliseconds: 300));
    expect(service.applyCalls, 1);
    service.done.complete(
      CountOutcome(
        changed: 1,
        matched: 0,
        added: BigInt.zero,
        taken: BigInt.from(45000),
      ),
    );
    await t.pumpAndSettle();
  });

  testWidgets('share: off until a count differs, then shares the variance', (
    t,
  ) async {
    await pump(t, service: _Service());
    ReportShareButton btn() =>
        t.widget<ReportShareButton>(find.byType(ReportShareButton));
    expect(btn().onTap, isNull);
    final fields = find.byType(TextField);
    await t.enterText(fields.at(1), '50'); // matches the system
    await t.pump();
    expect(btn().onTap, isNull);
    await t.enterText(fields.at(2), '49'); // differs
    await t.pump();
    expect(btn().onTap, isNotNull);
    await t.tap(find.byType(ReportShareButton));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    await t.pumpAndSettle();
    expect(find.text('Share as image'), findsOneWidget);
    expect(find.text('Share as PDF'), findsOneWidget);
  });

  testWidgets('the title starts below the bar and rows share one card', (
    t,
  ) async {
    t.view.padding = const FakeViewPadding(top: 47);
    await pump(t, service: _Service(), products: 5);
    final bar = t.getRect(find.byType(DsNavBar));
    expect(
      t.getRect(find.byType(DsLargeTitle)).top,
      greaterThanOrEqualTo(bar.bottom),
    );
    expect(find.byType(DsNumberField), findsNWidgets(5));
    expect(find.text('Count'), findsNWidgets(5)); // the empty-field hint
    expect(find.byType(DsDivider), findsNWidgets(4));
    final first = t.getRect(find.byType(DsNumberField).first);
    final second = t.getRect(find.byType(DsNumberField).at(1));
    final ds = t.element(find.byType(DsNumberField).first).ds;
    // Rows touch: no gap between them, as in every grouped list.
    expect(second.top - first.top, closeTo(ds.space(64), 0.01));
    // The chips scroll to the screen edge.
    final chips = find.ancestor(
      of: find.byType(DsChip).first,
      matching: find.byType(SingleChildScrollView),
    );
    expect(t.getRect(chips.first).left, 0);
  });

  testWidgets('the list scrolls under a blurred dock, last row reachable', (
    t,
  ) async {
    await pump(t, service: _Service(), products: 30);
    final dock = find.byType(DsBottomNavBackdrop);
    expect(dock, findsOneWidget);
    final list = t.getRect(find.byType(CustomScrollView));
    expect(list.bottom, greaterThan(t.getRect(dock).top));
    final button = t.widget<DsButton>(
      find.widgetWithText(DsButton, 'Apply differences'),
    );
    expect(button.onPressed, isNull); // nothing counted yet
    expect(button.isGreyWhenDisabled, isTrue);

    final position = t
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    position.jumpTo(position.maxScrollExtent);
    await _real(t);
    position.jumpTo(position.maxScrollExtent);
    await _real(t);
    expect(
      t.getRect(find.byType(DsNumberField).last).bottom,
      lessThanOrEqualTo(t.getRect(dock).top),
    );
  });

  testWidgets('a narrow Arabic phone with large text fits a counted row', (
    t,
  ) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(
      t,
      service: _Service(),
      products: 20,
      size: const Size(360, 740),
      locale: const Locale('ar'),
      theme: AppTheme.withDs(AppTheme.light, isDark: false, isBigFont: true),
    );
    await t.enterText(find.byType(TextField).at(1), '7');
    await t.pump();
    expect(t.takeException(), isNull);
  });
}
