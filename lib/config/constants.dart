import 'package:amana_pos/config/enum.dart';
import 'package:flutter/cupertino.dart';

class Constants {
  static const cachedProfile = 'cachedProfile';
  static const authToken = 'auth_token';
  static const refreshToken = 'refresh_token';
  static const isDarkTheme = 'is_dark_theme';
  static const appTheme = 'app_theme';
  static const isBigFontSize = 'is_big_font_size';
  static const appLocale = 'app_locale';
  static const animationPreference = 'animation_preference';
  static const xTenantID = 'x_tenant_iD';
  static const savedPrinter = 'saved_printer';
  // Same as Baraka: generated once, cached, sent on every request.
  static const deviceId = 'device_id';
  static String tempDeviceId = '';

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();
  static ScreenMode? currentSelectedMode = ScreenMode.light;
}
