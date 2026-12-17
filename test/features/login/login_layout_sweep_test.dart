import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/services/local/local_storage.dart';
import 'package:amana_pos/common/services/notifications/fcm_token_service.dart';
import 'package:amana_pos/features/login/domain/usecase/login_usecase.dart';
import 'package:amana_pos/features/login/presentation/bloc/login_bloc.dart';
import 'package:amana_pos/features/login/presentation/login_code_screen.dart';
import 'package:amana_pos/features/login/presentation/widgets/login_form.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _UseCase extends Mock implements LoginUseCase {}

class _Cache extends Mock implements CacheStorage {}

class _Fcm extends Mock implements FcmTokenService {}

const _widths = [320.0, 360.0, 384.0, 412.0, 800.0];
const _scales = [1.0, 1.3, 1.5, 2.0];

LoginBloc _bloc() => LoginBloc(
  useCase: _UseCase(),
  cacheStorage: _Cache(),
  fcmTokenService: _Fcm(),
);

Widget _host(Widget child, LoginBloc bloc, String locale, bool dark) =>
    BlocProvider.value(
      value: bloc,
      child: MaterialApp(
        theme: dark ? AppTheme.dark : AppTheme.light,
        locale: Locale(locale),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: DsScreen(child: child)),
      ),
    );

void main() {
  final screens = <String, Widget Function()>{
    'sign in': () => const LoginForm(),
    'enter code': () => const LoginCodeScreen(),
  };

  for (final entry in screens.entries) {
    for (final locale in ['en', 'ar']) {
      for (final dark in [false, true]) {
        testWidgets(
          '${entry.key} · $locale · ${dark ? 'dark' : 'light'}: no overflow',
          (t) async {
            for (final w in _widths) {
              for (final s in _scales) {
                t.view.physicalSize = Size(w, 800);
                t.view.devicePixelRatio = 1;
                t.platformDispatcher.textScaleFactorTestValue = s;
                final bloc = _bloc();
                await t.pumpWidget(_host(entry.value(), bloc, locale, dark));
                await t.pump(const Duration(milliseconds: 50));
                final err = t.takeException();
                expect(
                  err,
                  isNull,
                  reason:
                      '${entry.key} $locale w=$w scale=$s\n'
                      '${err is FlutterError ? err.toStringDeep() : err}',
                );
              }
            }
            t.view.reset();
            t.platformDispatcher.clearTextScaleFactorTestValue();
          },
        );
      }
    }
  }
}
