import 'package:flutter/material.dart';

import '../generated/ds_brand.g.dart';
import '../generated/ds_font.g.dart';
import '../generated/ds_primitives.g.dart';
import 'ds_layers.dart';
import 'ds_theme.dart';
import 'ds_type_scale.dart';

// Emits a full ThemeData so unmigrated Material widgets adopt tokens without
// any screen edits. This is what makes the day-one reskin real.
ThemeData dsThemeData({
  required DsThemeMode mode,
  required DsTypeScale scale,
  DsBrand brand = DsBrand.amana,
}) {
  final ds = DsTheme(mode: mode, scale: scale);
  final color = ds.color;
  final text = ds.text;
  final brandColors = DsBrandColors.table[brand]![mode]!;
  final isDark = mode == DsThemeMode.dark || mode == DsThemeMode.darkHc;

  final scheme = ColorScheme(
    brightness: isDark ? Brightness.dark : Brightness.light,
    primary: brandColors.brandBackgroundPrimary,
    onPrimary: color.globalForegroundOnAccent,
    secondary: brandColors.brandBackgroundSecondary,
    onSecondary: brandColors.brandForegroundPrimary,
    error: color.systemNegativeForegroundPrimary,
    onError: color.globalForegroundOnAccent,
    surface: color.globalBackgroundBase,
    onSurface: color.globalForegroundPrimary,
    surfaceTint: Colors.transparent,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: scheme.brightness,
    colorScheme: scheme,
    fontFamily: DsFont.family,
    fontFamilyFallback: DsFont.fallback,
    scaffoldBackgroundColor: color.globalBackgroundBase,
    canvasColor: color.globalBackgroundBase,
    dividerColor: color.globalBackgroundMuted,
    extensions: [ds],
    textTheme: TextTheme(
      displayLarge: text.largeTitle,
      headlineLarge: text.title1,
      headlineMedium: text.title2,
      titleLarge: text.title3,
      titleMedium: text.headline,
      bodyLarge: text.body,
      bodyMedium: text.callout,
      bodySmall: text.subheadline,
      labelLarge: text.footnote,
      labelMedium: text.caption1,
      labelSmall: text.caption2,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: color.globalBackgroundBase,
      foregroundColor: color.globalForegroundPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: color.globalBackgroundElevated,
      surfaceTintColor: Colors.transparent,
      shape: DsShape.rounded(DsRadius.xl),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: color.globalBackgroundElevated,
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: DsLayers(mode).scrim,
      dragHandleColor: color.globalForegroundTertiary,
      shape: DsShape.top(DsRadius.xl3),
    ),
    dividerTheme: DividerThemeData(color: color.globalBackgroundMuted, space: DsSpace.zero),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: color.globalBackgroundMuted,
      hintStyle: text.body.copyWith(color: color.globalForegroundTertiary),
      contentPadding: const EdgeInsets.all(DsSpace.md),
      border: DsInputBorder(
        borderRadius: BorderRadius.circular(DsRadius.md),
        borderSide: BorderSide.none,
      ),
    ),
  );
}
