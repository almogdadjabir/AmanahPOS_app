import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/locale_bloc/locale_bloc.dart';
import 'package:amana_pos/common/theme_bloc/theme_bloc.dart';
import 'package:amana_pos/config/enum.dart';
import 'package:amana_pos/features/settings/data/languages_repository.dart';
import 'package:amana_pos/features/settings/presentation/app_settings_screen.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Auth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _Locale extends MockBloc<LocaleEvent, LocaleState>
    implements LocaleBloc {}

class _Theme extends MockBloc<ThemeEvent, ThemeState> implements ThemeBloc {}

class _Languages extends Mock implements LanguagesRepository {}

void main() {
  late _Locale locale;
  late _Theme theme;

  setUp(() {
    locale = _Locale();
    theme = _Theme();
    whenListen(
      locale,
      const Stream<LocaleState>.empty(),
      initialState: LocaleState.initial(),
    );
    whenListen(
      theme,
      const Stream<ThemeState>.empty(),
      initialState: ThemeState.initial(),
    );
    final languages = _Languages();
    when(languages.load).thenAnswer((_) async => LanguagesRepository.builtIn);
    getIt.registerSingleton<LanguagesRepository>(languages);
  });

  tearDown(() => getIt.reset());

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 3600);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final auth = _Auth();
    whenListen(
      auth,
      const Stream<AuthState>.empty(),
      initialState: AuthState.initial(),
    );
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: auth),
          BlocProvider<LocaleBloc>.value(value: locale),
          BlocProvider<ThemeBloc>.value(value: theme),
        ],
        child: MaterialApp(
          theme: dsThemeData(
            mode: DsThemeMode.light,
            scale: DsTypeScale.regular,
          ),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const AppSettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('has the design system back button', (tester) async {
    await pump(tester);
    expect(find.byType(DsBackButton), findsOneWidget);
  });

  testWidgets('picks the language from the list on the screen', (tester) async {
    await pump(tester);
    await tester.tap(find.text('العربية'));
    verify(
      () => locale.add(const OnLocaleChanged(languageCode: 'ar')),
    ).called(1);

    await tester.tap(find.text('English'));
    verifyNever(() => locale.add(const OnLocaleChanged(languageCode: 'en')));
  });

  testWidgets('picks the screen colour, with no animations setting', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('Dark'));
    verify(
      () => theme.add(const OnThemeChangeEvent(mode: ScreenMode.dark)),
    ).called(1);

    expect(find.text('Same as my phone'), findsOneWidget);
    expect(find.text('Animations'), findsNothing);
  });
}
