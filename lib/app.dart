import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/config/enum.dart';
import 'package:amana_pos/common/locale_bloc/locale_bloc.dart';
import 'package:amana_pos/common/motion/motion.dart';
import 'package:amana_pos/common/services/app_lock_observer.dart';
import 'package:amana_pos/common/theme_bloc/theme_bloc.dart';
import 'package:amana_pos/config/constants.dart';
import 'package:amana_pos/config/providers/providers.dart';
import 'package:amana_pos/config/router/app_router.dart';
import 'package:amana_pos/config/router/route_observer.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/features/notification/presentation/bloc/notification_bloc.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

class App extends StatelessWidget {
  const App({super.key});

  static final AppRouter _router = AppRouter();
  static final APPRouterObserver _routeObserver = APPRouterObserver();

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: getAppProviders(context),
      // A language change re-renders old notifications server-side
      // (Accept-Language), so a loaded list is refreshed.
      child: BlocListener<LocaleBloc, LocaleState>(
        listenWhen: (p, c) => p.isLoaded && p.locale != c.locale,
        listener: (context, _) {
          final n = context.read<NotificationBloc>();
          if (n.state.notifications.isNotEmpty) {
            n.add(const OnNotificationInitial(force: true));
          }
          n.add(const OnLoadUnreadCount());
        },
        child: BlocBuilder<ThemeBloc, ThemeState>(
          buildWhen: (previous, current) =>
              previous.isDarkTheme != current.isDarkTheme ||
              previous.mode != current.mode ||
              previous.isBigFontSize != current.isBigFontSize,
          builder: (context, themeState) {
            return BlocBuilder<LocaleBloc, LocaleState>(
              buildWhen: (previous, current) =>
                  previous.locale != current.locale,
              builder: (context, localeState) {
                return MaterialApp(
                  debugShowCheckedModeBanner: false,
                  onGenerateTitle: (context) =>
                      AppLocalizations.of(context)!.appName,
                  navigatorKey: Constants.navigatorKey,
                  navigatorObservers: [_routeObserver],
                  initialRoute: RouteStrings.splash,
                  onGenerateRoute: _router.onGenerateRoute,
                  theme: AppTheme.withDs(
                    AppTheme.light,
                    isDark: false,
                    isBigFont: themeState.isBigFontSize,
                  ),
                  darkTheme: AppTheme.withDs(
                    AppTheme.dark,
                    isDark: true,
                    isBigFont: themeState.isBigFontSize,
                  ),
                  // "Same as my phone" keeps following it while open.
                  themeMode: themeState.mode == ScreenMode.device
                      ? ThemeMode.system
                      : themeState.isDarkTheme
                      ? ThemeMode.dark
                      : ThemeMode.light,
                  locale: localeState.locale,
                  localizationsDelegates: const [
                    AppLocalizations.delegate,
                    GlobalMaterialLocalizations.delegate,
                    GlobalWidgetsLocalizations.delegate,
                    GlobalCupertinoLocalizations.delegate,
                  ],
                  supportedLocales: AppLocalizations.supportedLocales,
                  builder: (context, child) {
                    return ValueListenableBuilder<bool>(
                      valueListenable: Motion.animationsEnabled,
                      builder: (context, enabled, _) {
                        final data = MediaQuery.of(context).copyWith(
                          // The phone's "reduce motion" wins.
                          disableAnimations:
                              MediaQuery.disableAnimationsOf(context) ||
                              !Motion.on,
                          textScaler: MediaQuery.textScalerOf(
                            context,
                          ).clamp(minScaleFactor: 0.9, maxScaleFactor: 1.15),
                        );
                        return MediaQuery(
                          data: data,
                          child: DsScaleScope(
                            child: AppLockObserver(child: child!),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}
