import 'package:amana_pos/core/fx/fx_local.dart';
import 'package:amana_pos/core/fx/fx_models.dart';
import 'package:amana_pos/core/fx/fx_service.dart';
import 'package:amana_pos/core/sync/db_change_notifier.dart';
import 'package:amana_pos/core/sync/sync_state_store.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/features/fx_pricing/presentation/settings/fx_history_screen.dart';
import 'package:amana_pos/features/fx_pricing/presentation/settings/fx_settings_format.dart';
import 'package:amana_pos/features/fx_pricing/presentation/settings/fx_settings_screen.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockService extends Mock implements FxService {}

class _MockState extends Mock implements SyncStateStore {}

FxBusiness _biz({bool enabled = true}) => FxBusiness.fromRow('b1', 3, {
  'fx_enabled': enabled,
  'fx_currency': enabled ? 'USD' : null,
  'fx_default_margin_pct': '12',
  'fx_rounding_step': '1000',
  'fx_rounding_mode': 'nearest',
  'fx_rate': '6600',
  'fx_rate_event_id': 'e1',
  'fx_rate_confirmed_at': '2026-12-11T07:12:00Z',
  'currency': 'SDG',
  'timezone': 'Africa/Khartoum',
})!;

FxRateEvent _event(
  String id,
  String rate,
  String status, {
  String? name,
  String? device,
  int n = 0,
  String at = '2026-12-11T07:12:00Z',
}) => FxRateEvent(
  id: id,
  rate: Decimal.parse(rate),
  pricingCurrency: 'USD',
  confirmedAt: DateTime.parse(at),
  effectiveAt: DateTime.parse(at),
  status: status,
  confirmedByName: name,
  deviceId: device,
  productsRepriced: n,
  local: status == 'pending',
);

void main() {
  final clock = BusinessClock(
    timezone: () => 'Africa/Khartoum',
    now: () => DateTime.utc(2026, 12, 11, 9, 0),
  );

  setUpAll(() {
    registerFallbackValue(
      const FxSettingsInput(
        enabled: true,
        defaultMarginPct: '0',
        roundingStep: '0',
        roundingMode: 'nearest',
      ),
    );
  });

  late _MockService svc;
  late DbChangeNotifier notifier;

  setUp(() {
    svc = _MockService();
    notifier = DbChangeNotifier();
    when(() => svc.business()).thenAnswer((_) async => _biz());
    when(() => svc.currencies()).thenAnswer((_) async => const []);
    when(() => svc.history()).thenAnswer(
      (_) async => [
        _event('e1', '6600', 'applied', name: 'Ahmed', device: 'd'),
      ],
    );
    when(() => svc.takeSettingsNotice()).thenAnswer((_) async => null);
    when(() => svc.saveSettings(any())).thenAnswer((_) async {});
  });

  tearDown(() => notifier.dispose());

  Future<void> pump(
    WidgetTester t,
    Widget home, {
    Locale locale = const Locale('en'),
  }) async {
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    );
    await t.pump(const Duration(milliseconds: 200));
  }

  Widget settings({
    String? Function(String, String, Map<String, dynamic>)? msg,
  }) => FxSettingsScreen(
    service: svc,
    notifier: notifier,
    clock: clock,
    catalogMessage: msg,
    debounce: const Duration(milliseconds: 10),
  );

  testWidgets('on: today, rules and the confirmed line show', (t) async {
    await pump(t, settings());
    expect(find.text('Price in dollars'), findsWidgets);
    expect(find.text('TODAY'), findsOneWidget);
    expect(find.text('6,600'), findsOneWidget);
    expect(find.text('Confirmed today 9:12 by Ahmed'), findsOneWidget);
    expect(find.text('Rate history'), findsOneWidget);
    expect(find.text('RULES'), findsOneWidget);
    expect(find.text('Nearest'), findsOneWidget);
  });

  testWidgets('off: only the explanation shows', (t) async {
    when(() => svc.business()).thenAnswer((_) async => _biz(enabled: false));
    await pump(t, settings());
    expect(
      find.textContaining('Prices stay exactly as they are'),
      findsOneWidget,
    );
    expect(find.text('RULES'), findsNothing);
  });

  testWidgets('turning it on saves with the USD default', (t) async {
    when(() => svc.business()).thenAnswer((_) async => _biz(enabled: false));
    await pump(t, settings());
    await t.tap(
      find.byType(Switch).evaluate().isEmpty
          ? find.byWidgetPredicate(
              (w) => w.runtimeType.toString() == 'DsSwitch',
            )
          : find.byType(Switch),
    );
    await t.pump(const Duration(milliseconds: 50));
    final input =
        verify(() => svc.saveSettings(captureAny())).captured.single
            as FxSettingsInput;
    expect(input.enabled, true);
    expect(input.currency, 'USD');
  });

  testWidgets('typing the profit saves the changed value', (t) async {
    await pump(t, settings());
    final field = find.byType(TextField).first;
    await t.enterText(field, '15');
    await t.pump(const Duration(milliseconds: 100));
    final input =
        verify(() => svc.saveSettings(captureAny())).captured.last
            as FxSettingsInput;
    expect(input.defaultMarginPct, '15');
    expect(input.enabled, true);
  });

  testWidgets('a refused setting shows the catalog message', (t) async {
    when(
      () => svc.takeSettingsNotice(),
    ).thenAnswer((_) async => 'FX_CURRENCY_LOCKED');
    await pump(t, settings(msg: (code, lang, p) => 'Locked: $code'));
    expect(find.text('Could not save'), findsOneWidget);
    expect(find.text('Locked: FX_CURRENCY_LOCKED'), findsOneWidget);
  });

  testWidgets('Arabic renders right to left', (t) async {
    await pump(t, settings(), locale: const Locale('ar'));
    expect(find.text('التسعير بالدولار'), findsWidgets);
    expect(
      Directionality.of(t.element(find.byType(FxSettingsScreen))),
      TextDirection.rtl,
    );
  });

  testWidgets('history lists every status', (t) async {
    when(() => svc.history()).thenAnswer(
      (_) async => [
        _event('1', '6600', 'applied', name: 'Ahmed', device: 'd', n: 128),
        _event(
          '2',
          '6100',
          'superseded',
          name: 'Sara',
          device: 'd',
          at: '2026-12-09T08:05:00Z',
        ),
        _event(
          '3',
          '5800',
          'rejected',
          name: 'Sara',
          device: 'd',
          at: '2026-12-06T07:02:00Z',
        ),
        _event(
          '4',
          '6700',
          'pending',
          name: 'Ahmed',
          at: '2026-12-11T08:30:00Z',
        ),
      ],
    );
    await pump(
      t,
      FxHistoryScreen(service: svc, notifier: notifier, clock: clock),
    );
    expect(find.text('Applied'), findsOneWidget);
    expect(find.text('Replaced by newer'), findsOneWidget);
    expect(find.text('Not saved'), findsOneWidget);
    expect(find.text('Waiting to send'), findsOneWidget);
    expect(find.text('6,600'), findsOneWidget);
    expect(find.textContaining('Today 9:12 · Ahmed · Phone'), findsOneWidget);
    expect(find.textContaining('Dashboard'), findsNothing);
    expect(find.text('128'), findsOneWidget);
  });

  testWidgets('history empty state', (t) async {
    when(() => svc.history()).thenAnswer((_) async => []);
    await pump(
      t,
      FxHistoryScreen(service: svc, notifier: notifier, clock: clock),
    );
    expect(find.text('No rates yet'), findsOneWidget);
  });

  group('entry rows', () {
    final state = _MockState();
    setUp(() {
      if (getIt.isRegistered<SyncStateStore>()) {
        getIt.unregister<SyncStateStore>();
      }
      getIt.registerSingleton<SyncStateStore>(state);
    });
    tearDown(() => getIt.unregister<SyncStateStore>());

    test(
      'a manager sees Rate history only with the capability and FX on',
      () async {
        when(
          () => state.capabilities(),
        ).thenAnswer((_) async => {'fx_pricing'});
        when(() => svc.isEnabled()).thenAnswer((_) async => true);
        expect(await FxFormat.historyVisible(svc), true);
        when(() => svc.isEnabled()).thenAnswer((_) async => false);
        expect(await FxFormat.historyVisible(svc), false);
        when(() => state.capabilities()).thenAnswer((_) async => {'push'});
        when(() => svc.isEnabled()).thenAnswer((_) async => true);
        expect(await FxFormat.historyVisible(svc), false);
      },
    );

    test('the owner row needs the capability', () async {
      when(() => state.capabilities()).thenAnswer((_) async => {'fx_pricing'});
      expect(await FxFormat.available(), true);
      when(() => state.capabilities()).thenAnswer((_) async => <String>{});
      expect(await FxFormat.available(), false);
    });
  });
}
