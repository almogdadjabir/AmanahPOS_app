import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/core/sync/outbox/outbox_store.dart';
import 'package:amana_pos/features/settings/presentation/widgets/settings_actions.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Auth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _Outbox extends Mock implements OutboxStore {}

const _signedIn = AuthState(authStatus: AuthStatus.success, isLoggedIn: true);
const _busy = AuthState(authStatus: AuthStatus.loading, isLoggedIn: true);

void main() {
  late _Auth auth;
  late StreamController<AuthState> states;

  setUp(() {
    auth = _Auth();
    states = StreamController<AuthState>.broadcast();
    whenListen(auth, states.stream, initialState: _signedIn);
    final outbox = _Outbox();
    when(outbox.unsyncedCount).thenAnswer((_) async => 0);
    getIt
      ..registerSingleton<AuthBloc>(auth)
      ..registerSingleton<OutboxStore>(outbox);
  });

  tearDown(() async {
    await states.close();
    await getIt.reset();
  });

  Future<void> confirm(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => confirmLogout(context),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('shows the signing-out HUD until the bloc reports back', (
    tester,
  ) async {
    await confirm(tester);
    verify(() => auth.add(const OnLogoutEvent())).called(1);
    expect(find.text('Signing out…'), findsOneWidget);

    states.add(_busy);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Signing out…'), findsOneWidget);

    states.add(AuthState.initial());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Signing out…'), findsNothing);
  });

  testWidgets('a refused sign-out closes the HUD', (tester) async {
    await confirm(tester);
    states
      ..add(_busy)
      ..add(
        const AuthState(
          authStatus: AuthStatus.failure,
          isLoggedIn: true,
          responseError: 'offline',
        ),
      );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Signing out…'), findsNothing);
  });

  testWidgets('never traps the user when the bloc does not answer', (
    tester,
  ) async {
    await confirm(tester);
    await tester.pump(const Duration(seconds: 46));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Signing out…'), findsNothing);
  });

  testWidgets('waits for a running refresh before asking to sign out', (
    tester,
  ) async {
    when(() => auth.state).thenReturn(_busy);
    await confirm(tester);
    verifyNever(() => auth.add(const OnLogoutEvent()));

    states.add(_signedIn);
    await tester.pump();
    verify(() => auth.add(const OnLogoutEvent())).called(1);

    states.add(AuthState.initial());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  });
}
