import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';

/// Raw Nile Ledger palette. Feature code reads colours from
/// `context.appColors`; hex values live only in `lib/theme/`.
abstract final class AppColors {
  AppColors._();

  // Brand
  static const Color primary = DsPalette.amana600;
  static const Color primaryDark = DsPalette.amana700;
  static const Color primaryLight = DsPalette.amana50;

  // Cash (amber is for cash only)
  static const Color secondary = Color(0xFFB7791F);
  static const Color secondaryDark = Color(0xFF7A4E05);
  static const Color secondaryLight = Color(0xFFFBF1DC);

  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);

  // Legacy neutral scale, kept so older call sites compile; warm values.
  static const Color slate50 = Color(0xFFF6F4EF);
  static const Color slate100 = Color(0xFFEEEBE4);
  static const Color slate200 = Color(0xFFE5E1D8);
  static const Color slate300 = Color(0xFFCFC9BC);
  static const Color slate400 = Color(0xFF958E80);
  static const Color slate500 = Color(0xFF716B60);
  static const Color slate600 = Color(0xFF58534A);
  static const Color slate700 = Color(0xFF3A3630);
  static const Color slate800 = Color(0xFF24312F);
  static const Color slate900 = Color(0xFF1C1A17);
  static const Color slate950 = Color(0xFF0B1211);

  // Status
  static const Color success = DsPalette.green700;
  static const Color successLight = DsPalette.green100;
  static const Color danger = DsPalette.red700;
  static const Color dangerLight = DsPalette.red100;
  static const Color warning = DsPalette.orange700;
  static const Color warningLight = DsPalette.orange100;
  static const Color info = DsPalette.blue700;
  static const Color infoLight = DsPalette.blue100;

  // Fixed fills for white glyphs (readable in light and dark)
  static const Color manageAmber = Color(0xFFB26A00);
  static const Color swipeSlate = Color(0xFF475569);
  static const Color whatsapp = Color(0xFF1FA855);

  // POS-specific
  static const Color sale = primary;
  static const Color refund = danger;
  static const Color cash = Color(0xFFB7791F);
  static const Color card = Color(0xFF5B55D6);
  static const Color stockLow = warning;
  static const Color profit = success;

  // Light. Values mirror the design system (DsPalette / DsColors.light /
  // DsLayers); amana_design_system is the source of truth.
  static const Color lightBackground = DsPalette.gray100;
  static const Color lightSurface = DsPalette.baseWhite;
  static const Color lightSurfaceSoft = DsPalette.gray200;
  static const Color lightSurfaceRaised = DsPalette.baseWhite;
  static const Color lightBorder = Color(0xFFC6C6C8);
  static const Color lightBorderStrong = Color(0xFF7C7C80);
  // Elevated layer (sheets, dialogs, menus). Light: same as base, per HIG;
  // soft = DsLayers.elevatedFill (light).
  static const Color lightElevatedSurface = DsPalette.baseWhite;
  static const Color lightElevatedSurfaceSoft = DsPalette.gray100;
  static const Color lightElevatedSurfaceRaised = DsPalette.baseWhite;
  static const Color lightElevatedBorder = Color(0xFFC6C6C8);
  static const Color lightTextPrimary = DsPalette.gray975;
  static const Color lightTextSecondary = DsPalette.gray800;
  static const Color lightTextHint = DsPalette.gray700;
  static const Color lightDisabled = Color(0xFF958E80);
  static const Color lightPrimaryStrong = Color(0xFF0B5D56);
  static const Color lightDigitalTint = Color(0xFFEEEEFC);
  static const Color lightDigitalInk = Color(0xFF3730A3);
  static const Color lightCashTint = Color(0xFFFBF1DC);
  static const Color lightCashInk = Color(0xFF7A4E05);
  static const Color lightPremium = Color(0xFFA8822F);
  static const Color lightPremiumTint = Color(0xFFFBF3E1);
  static const Color lightChartTrack = Color(0x240F766E);
  static const Color lightShadow = Color(0x14000000);
  static const List<Color> lightHeroGradient = [
    Color(0xFF0F766E),
    Color(0xFF0B5D56),
  ];

  // Dark. Values mirror the design system (DsPalette / DsColors.dark /
  // DsLayers); amana_design_system is the source of truth.
  static const Color darkBackground = DsPalette.gray975;
  static const Color darkSurface = DsPalette.gray925;
  static const Color darkSurfaceSoft = DsPalette.gray950;
  static const Color darkSurfaceRaised = DsPalette.gray925;
  static const Color darkBorder = DsPalette.gray900;
  static const Color darkBorderStrong = Color(0xFF7C7C80);
  // Elevated layer. Soft = DsLayers.elevatedFill (dark), lighter than the
  // sheet; raised one step lighter again.
  static const Color darkElevatedSurface = DsPalette.gray925;
  static const Color darkElevatedSurfaceSoft = Color(0xFF2C2C2E);
  static const Color darkElevatedSurfaceRaised = DsPalette.gray900;
  static const Color darkElevatedBorder = DsPalette.gray800;
  static const Color darkTextPrimary = DsPalette.gray75;
  static const Color darkTextSecondary = DsPalette.gray500;
  static const Color darkTextHint = Color(0xFF98989D);
  static const Color darkDisabled = Color(0xFF5C6E6A);
  static const Color darkPrimary = DsPalette.amana400;
  static const Color darkPrimaryContainer = DsPalette.amana975;
  static const Color darkOnPrimary = DsPalette.amana975;
  static const Color darkPrimaryStrong = DsPalette.amana300;
  static const Color darkCash = Color(0xFFE8B04A);
  static const Color darkCashTint = Color(0xFF2B220F);
  static const Color darkCashInk = Color(0xFFF2C46B);
  static const Color darkDigital = Color(0xFF8E89F2);
  static const Color darkDigitalTint = Color(0xFF1E1D3A);
  static const Color darkDigitalInk = Color(0xFFB4B1FA);
  static const Color darkSuccess = DsPalette.green500;
  static const Color darkSuccessContainer = DsPalette.green975;
  static const Color darkDanger = DsPalette.red400;
  static const Color darkDangerContainer = DsPalette.red975;
  static const Color darkWarning = DsPalette.orange500;
  static const Color darkWarningContainer = DsPalette.orange975;
  static const Color darkInfo = DsPalette.blue400;
  static const Color darkInfoContainer = DsPalette.blue975;
  static const Color darkPremium = Color(0xFFE7C273);
  static const Color darkPremiumTint = Color(0xFF2E2408);
  static const Color darkChartTrack = Color(0x244CC2B0);
  static const Color darkShadow = Color(0x00000000);
  static const List<Color> darkHeroGradient = [
    Color(0xFF1F3D39),
    Color(0xFF1A312E),
  ];
}
