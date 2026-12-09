import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../generated/ds_brand.g.dart';
import '../theme/ds_context.dart';
import '../theme/ds_theme.dart';
import 'ds_nav_bar.dart';
import 'ds_scope.dart';

/// The tab shell: a blurred [navBar] over the body and a [bottom] area (tab
/// bar, optionally with a cart strip above it) that content scrolls under.
///
/// Like [DsPage] this is the only place a `Scaffold` is built, so the app's
/// main screen never touches one. System bars follow the theme mode.
class DsShell extends StatelessWidget {
  const DsShell({required this.navBar, required this.body, this.bottom, super.key});

  final Widget navBar;
  final Widget body;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final mode = DsTheme.of(context).mode;
    final isDark = mode == DsThemeMode.dark || mode == DsThemeMode.darkHc;
    final iconBrightness = isDark ? Brightness.light : Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: iconBrightness,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: ds.color.globalBackgroundElevated,
        systemNavigationBarIconBrightness: iconBrightness,
      ),
      child: Scaffold(
        extendBody: true,
        backgroundColor: ds.color.globalBackgroundBase,
        body: DsNavBarOverlay(
          navBar: navBar,
          child: DsShellScope(child: body),
        ),
        bottomNavigationBar: bottom,
      ),
    );
  }
}
