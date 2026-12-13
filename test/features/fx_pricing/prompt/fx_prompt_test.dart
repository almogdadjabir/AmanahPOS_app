import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/core/fx/fx_local.dart';
import 'package:amana_pos/core/fx/fx_models.dart';
import 'package:amana_pos/core/fx/fx_pricing.dart';
import 'package:amana_pos/core/fx/fx_service.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/features/business/data/models/responses/business_response_dto.dart';
import 'package:amana_pos/features/fx_pricing/presentation/prompt/fx_prompt_cubit.dart';
import 'package:amana_pos/features/fx_pricing/presentation/prompt/fx_prompt_host.dart';
import 'package:amana_pos/features/login/data/models/otp_verify_response.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Fx extends Mock implements FxService {}

class _Auth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

FxPromptInfo _info({required bool show}) => FxPromptInfo(
  show: show,
  lastRate: Decimal.parse('6000'),
  currency: 'USD',
  localCurrency: 'SDG',
  localDecimals: 2,
);

FxPreview _preview() => FxPreview(
  changes: [
    FxChange(
      id: 'p1',
      name: 'iPhone 15 128 GB',
      oldPrice: Decimal.parse('6210000'),
      newPrice: Decimal.parse('6831000'),
      oldCost: Decimal.parse('5400000'),
      newCost: Decimal.parse('5940000'),
    ),
  ],
  stockValueBefore: Decimal.parse('41200000'),
  stockValueAfter: Decimal.parse('45320000'),
);

FxBusiness? _biz() => FxBusiness.fromRow('b1', 3, {
  'fx_enabled': true,
  'fx_currency': 'USD',
  'fx_rate': '6000',
  'fx_rate_confirmed_at': '2026-12-10T09:00:00Z',
  'currency': 'SDG',
});

void main() {
  late _Fx fx;
  final clock = BusinessClock(
    timezone: () => 'Africa/Khartoum',
    now: () => DateTime.utc(2026, 12, 11, 6),
  );

  setUpAll(() {
    registerFallbackValue(Decimal.zero);
    registerFallbackValue(FxExclusions.none);
  });

  setUp(() {
    fx = _Fx();
    when(() => fx.business()).thenAnswer((_) async => _biz());
    when(() => fx.currencies()).thenAnswer((_) async => const []);
    when(
      () => fx.preview(any(), exclusions: any(named: 'exclusions')),
    ).thenAnswer((_) async => _preview());
  });

  FxPromptCubit cubit() => FxPromptCubit(
    service: fx,
    clock: clock,
    debounce: const Duration(milliseconds: 10),
  );

  group('FxPromptCubit', () {
    test(
      'loads show=true for the owner/manager answer and previews the last rate',
      () async {
        when(() => fx.promptInfo()).thenAnswer((_) async => _info(show: true));
        final c = cubit();
        await c.load();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(c.state.show, isTrue);
        expect(c.state.rateText, '6,000');
        expect(c.state.lastConfirmedYesterday, isTrue);
        expect(c.state.preview?.count, 1);
        expect(c.state.canApply, isTrue);
        await c.close();
      },
    );

    test(
      'show=false from the service (cashier, done today) stays hidden',
      () async {
        when(() => fx.promptInfo()).thenAnswer((_) async => _info(show: false));
        final c = cubit();
        await c.load();
        expect(c.state.show, isFalse);
        verifyNever(
          () => fx.preview(any(), exclusions: any(named: 'exclusions')),
        );
        await c.close();
      },
    );

    test(
      'typing a rate debounces one preview and shows the % change',
      () async {
        when(() => fx.promptInfo()).thenAnswer((_) async => _info(show: true));
        final c = cubit();
        await c.load();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        clearInteractions(fx);
        c.onRateText('6,');
        c.onRateText('6,6');
        c.onRateText('6,600');
        expect(c.state.canApply, isFalse);
        await Future<void>.delayed(const Duration(milliseconds: 60));
        verify(
          () => fx.preview(
            Decimal.parse('6600'),
            exclusions: any(named: 'exclusions'),
          ),
        ).called(1);
        expect(c.state.changeFraction, Decimal.parse('0.1'));
        expect(c.state.canApply, isTrue);
        await c.close();
      },
    );

    test('a rate the server would refuse greys Apply', () async {
      when(() => fx.promptInfo()).thenAnswer((_) async => _info(show: true));
      when(
        () => fx.preview(
          Decimal.parse('99999999999'),
          exclusions: any(named: 'exclusions'),
        ),
      ).thenThrow(const FxRateInvalidException());
      final c = cubit();
      await c.load();
      c.onRateText('99,999,999,999');
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(c.state.invalid, isTrue);
      expect(c.state.canApply, isFalse);
      expect(await c.apply(), isNull);
      verifyNever(
        () => fx.confirmRate(any(), exclusions: any(named: 'exclusions')),
      );
      await c.close();
    });

    test('empty or zero rate keeps Apply grey', () async {
      when(() => fx.promptInfo()).thenAnswer((_) async => _info(show: true));
      final c = cubit();
      await c.load();
      c.onRateText('');
      expect(c.state.canApply, isFalse);
      c.onRateText('0');
      expect(c.state.canApply, isFalse);
      await c.close();
    });

    test(
      'apply calls confirmRate once with the typed rate and exclusions',
      () async {
        when(() => fx.promptInfo()).thenAnswer((_) async => _info(show: true));
        when(
          () => fx.confirmRate(any(), exclusions: any(named: 'exclusions')),
        ).thenAnswer(
          (_) async => const FxApplyResult(eventId: 'e1', repriced: 128),
        );
        final c = cubit();
        await c.load();
        c.setExclusions(const FxExclusions(categoryIds: {'c1'}));
        c.onRateText('6,600');
        await Future<void>.delayed(const Duration(milliseconds: 60));
        final n = await c.apply();
        expect(n, 128);
        final captured = verify(
          () => fx.confirmRate(
            captureAny(),
            exclusions: captureAny(named: 'exclusions'),
          ),
        ).captured;
        expect(captured[0], Decimal.parse('6600'));
        expect((captured[1] as FxExclusions).categoryIds, {'c1'});
        expect(c.state.show, isFalse);
        await c.close();
      },
    );

    test('Not now asks the service to hide it for today', () async {
      when(() => fx.promptInfo()).thenAnswer((_) async => _info(show: true));
      when(() => fx.notNow()).thenAnswer((_) async {});
      final c = cubit();
      await c.load();
      await c.notNow();
      verify(() => fx.notNow()).called(1);
      expect(c.state.show, isFalse);
      await c.close();
    });
  });

  group('FxPromptHost', () {
    late _Auth auth;

    setUp(() {
      auth = _Auth();
      getIt
        ..registerSingleton<FxService>(fx)
        ..registerSingleton<BusinessClock>(clock);
    });

    tearDown(() async => getIt.reset());

    Future<void> pump(WidgetTester tester, String role) async {
      whenListen(
        auth,
        const Stream<AuthState>.empty(),
        initialState: AuthState(
          isLoggedIn: true,
          profile: User(id: 'u1', role: role),
          defaultBusiness: BusinessData(id: 't1', businessType: 'shop'),
        ),
      );
      await tester.pumpWidget(
        BlocProvider<AuthBloc>.value(
          value: auth,
          child: MaterialApp(
            theme: dsThemeData(
              mode: DsThemeMode.light,
              scale: DsTypeScale.regular,
            ),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const FxPromptHost(child: SizedBox.expand()),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    }

    testWidgets('a cashier never gets the prompt (the service is not asked)', (
      tester,
    ) async {
      when(() => fx.promptInfo()).thenAnswer((_) async => _info(show: true));
      await pump(tester, 'cashier');
      verifyNever(() => fx.promptInfo());
      expect(find.text('Apply new prices'), findsNothing);
    });

    for (final role in ['owner', 'manager']) {
      testWidgets('a $role gets the sheet when the service says so', (
        tester,
      ) async {
        when(() => fx.promptInfo()).thenAnswer((_) async => _info(show: true));
        when(() => fx.notNow()).thenAnswer((_) async {});
        await pump(tester, role);
        expect(find.text('Today’s dollar rate'), findsOneWidget);
        expect(find.text('Apply new prices'), findsOneWidget);
        await tester.tap(find.text('Not now'));
        await tester.pumpAndSettle();
        verify(() => fx.notNow()).called(1);
        expect(find.text('Apply new prices'), findsNothing);
      });
    }

    testWidgets('nothing opens when the service says no', (tester) async {
      when(() => fx.promptInfo()).thenAnswer((_) async => _info(show: false));
      await pump(tester, 'owner');
      expect(find.text('Apply new prices'), findsNothing);
    });
  });
}
