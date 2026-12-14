# Apple HIG visual audit (Phase 1, no code changed)

Flutter 3.44.7 (supports `RoundedSuperellipseBorder`, `ClipRSuperellipse`). Scope: `lib/` and `packages/amana_design_system/lib/`.
Method: targeted grep counts plus reading the theme, sheet, overlay, list, field, nav and shadow code. I did not open each of the ~150 `BorderRadius.circular` call sites, so radius counts are exact but concentricity findings are sampled. The Apple/Flutter reference pages were not fetched; the rules come from your brief.

## 1. Scores

| Category | /10 | Why |
|---|---|---|
| Radius | 5 | Token scale exists (4/8/12/16/20/24/32/80) but every shape is `BorderRadius.circular`. 0 uses of `RoundedSuperellipseBorder` or `StadiumBorder`. `full` is 80, not height/2. Raw numbers in features (`circular(14)`, `kitCardDecoration(radius: 20)`). |
| Borders | 4 | 41 `Border.all`/`Border(` sites, all 1 logical px, none hairline (0 uses of `devicePixelRatio`). Sheets rely on a 1px border (`globalForegroundDisabled`) to separate children. Material `cardTheme` draws a border and a shadow path. |
| Shadows | 3 | Light `shadowDefault` is grey `#999999` at 20% (not black) and sits on about 25 in-content cards. Brand/violet glows in nav, tab bar and the focused field. Dark mode has the same glow code. |
| Color layering | 3 | Container and child share a token (see 3a). No "elevated fill" step. Dark `muted` is darker than base, so inside a sheet it inverts. |
| Sheets/Dialogs | 5 | Central helper already exists (`showDsSheet`, `DsOverlay`, `DsAlertDialog`, `DsActionSheet`), and 0 raw `showModalBottomSheet`/`showDialog` calls. Gaps: dialog radius 32, bridge theme drift (24 vs 32), no medium/large detents, blur barrier instead of a plain 30-40% dim. |

## 2. Findings

| file:line | widget | issue | rule | sev | fix |
|---|---|---|---|---|---|
| `ds_overlay.dart:~83` | `DsOverlay` sheet body | bg = `globalBackgroundElevated` | layering | High | keep as container; children move one step (see 3a) |
| `ds_list.dart:217` `_listBackground` | `DsList` / grouped card | bg = `globalBackgroundElevated`, same as sheet | layering | High | inside `DsSheetScope` use `elevatedFill` |
| `ds_field_frame.dart:~58` | field frame | `Elevated` fill, same as sheet | layering | High | `elevatedFill` in sheet, drop sheet border |
| `ds_segmented_control.dart:293` | thumb | `Elevated` + 1px border | layering/borders | Med | fill step, no border |
| `ds_chip.dart:135`, `ds_scope.dart:edge` | chips, `DsSheetScope.edge` | border used as a layering workaround | borders | High | delete `edge()`, use fill contrast |
| `page_kit.dart:101` `kitCardDecoration` | cards | `Elevated` fill + hard-coded `0x0A000000` shadow, raw radius 20 | layering/shadow/radius | Med | tokens, no shadow |
| `link_pos_screen.dart:194` | code boxes | hard-coded `0x0F000000` shadow, `circular(14)` | shadow/radius | Low | tokens |
| `ds_effects.dart:24` `shadowFocus` | focused field (`ds_field_frame.dart:62`) | brand colour glow, spread 0.5 | shadow | **High (glow)** | 2px accent ring or fill change, no glow |
| `ds_bottom_nav.dart:578-595` | nav indicator | brand-coloured shadows, alpha .35/.50, spread 1.2/.5 | shadow | **High (glow)** | black only, ≤12% |
| `ds_bottom_nav.dart:727`, `ds_tab_bar.dart:237` | active tab/action | `accentViolet…Primary` shadow with blur+spread | shadow | **High (glow)** | remove |
| `ds_effects.dart:8` `shadowCard` | offset 36, blur 16, spread -24 | exotic shape | shadow | Low | delete if unused |
| `ds_semantic.g.dart:406` | `shadowDefault` light | `0x33999999` grey | shadow | Med | black @ 6-10% |
| ~25 `shadowDefault` users (`ds_list:218`, `ds_form:61`, `ds_keypad:54`, `ds_tile_button:119`, `ds_button:340`, `home_card:20`, `product_row:369`, `debts_screen:74`, `report_widgets:19`, `cart_peek:32` …) | in-content cards | shadows on regular cards | shadow | Med | float-only (menus, FAB, sheet, cart_peek) |
| `ds_surface.dart:36` | `ringColor` | `BoxShadow(spreadRadius: 2)` fake border | shadow | Low | border or remove |
| `ds_material_bridge.dart:30-83` | `dsThemeData` | `ColorScheme` has no `surfaceTint`, so it defaults to primary; dialog/sheet themes have no `surfaceTintColor`; sheet radius `xl2`(24) vs `DsOverlay` `xl3`(32) | shadow/sheets | Med | transparent tint, align radius (verify which theme is active) |
| `app_theme.dart:224-228` | `cardTheme` | border + shadowColor, `colors.shadow` unverified as black | border/shadow | Med | no border, black shadow |
| `ds_alert_dialog.dart:77` | dialog | radius 32 (Apple ≈14-20) | radius | Med | 20 |
| `ds_sheet.dart:8-9,103` | barrier | `gray925` @50% + blur 8 | sheets | Low | black 35%; keep blur only if perf-guarded |
| all `Border.all` (41) | various | 1 logical px, not hairline | borders | Med | `DsHairline.of(context)` |
| `lib/theme/app_theme.dart` | 85 `Colors.*` | legacy theme file, hard-coded | tokens | Low | fold into DS tokens |
| `app_colors.dart`, `receipt_paper.dart` | `Color(0x…)` | 91 in lib (many are intentional paper/print colours) | tokens | Low | review, leave receipt paper |

## 3. Root causes

**a) Sheet and children share a colour.**
- Light: sheet `globalBackgroundElevated` = white. `DsList`, `DsFieldFrame`, segmented thumb and `kitCardDecoration` all also use `globalBackgroundElevated` = white. `ds_semantic.g.dart:340`.
- Dark: sheet and children are both `gray925` = `#1C1C1C`. `ds_semantic.g.dart:422`.
- The earlier fix was the `DsSheetScope` workaround (`ds_scope.dart`): flatten lists, then draw a 1px `globalForegroundDisabled` border. That is the border-as-separator pattern the brief forbids, and it still leaves fields on the same fill.
- The token set has only three levels: base, elevated, muted. There is no "component inside elevated" step.
  - Light `muted` = `gray200` (greyer than Apple's `#F2F2F7`).
  - Dark `muted` = `gray950` `#111112`, **darker** than the sheet, so it reads as a hole.
  - Dark `elevated` is `#1C1C1C`, not Apple's `#1C1C1E`. The palette has no `#2C2C2E` step (`gray900` is `#3A3A3C`).

**b) Neon glow in dark mode.** Coloured shadows, not `shadowColor`:
- `ds_bottom_nav.dart:578-595`: brand colour at alpha .35/.5 with spread.
- `ds_bottom_nav.dart:727` and `ds_tab_bar.dart:237`: `accentViolet…Primary`, which is a saturated colour that glows on a near-black background.
- `ds_effects.dart:24` `shadowFocus`: brand glow on every focused field.
- Secondary: dark `shadowDefault` is black @20% (`ds_semantic.g.dart:488`), so cards sit in a muddy halo. M3 tint may add a brand wash wherever Material elevation is used (see bridge row).

## 4. Proposed tokens (drop-in, new file `theme/ds_hig_tokens.dart`)

```dart
import 'package:flutter/material.dart';

abstract final class DsCorner {            // radius scale
  static const double xs = 6, sm = 10, md = 14, lg = 20, xl = 28;
  static double concentric(double outer, double inset) => (outer - inset).clamp(0, outer);
  static ShapeBorder shape(double r) => RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(r));
  static const ShapeBorder pill = StadiumBorder();
  static const ShapeBorder sheetTop = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)));
}

@immutable
class DsLayers extends ThemeExtension<DsLayers> {
  const DsLayers({required this.background, required this.surface, required this.surfaceTertiary,
    required this.elevatedBackground, required this.elevatedSurface, required this.fill,
    required this.separator, required this.shadow});
  final Color background, surface, surfaceTertiary, elevatedBackground, elevatedSurface, fill, separator, shadow;

  static const light = DsLayers(
    background: Color(0xFFF2F2F7), surface: Color(0xFFFFFFFF), surfaceTertiary: Color(0xFFF2F2F7),
    elevatedBackground: Color(0xFFFFFFFF), elevatedSurface: Color(0xFFF2F2F7),
    fill: Color(0x1F787880), separator: Color(0x4A3C3C43), shadow: Color(0x14000000));
  static const dark = DsLayers(
    background: Color(0xFF000000), surface: Color(0xFF1C1C1E), surfaceTertiary: Color(0xFF2C2C2E),
    elevatedBackground: Color(0xFF1C1C1E), elevatedSurface: Color(0xFF2C2C2E),
    fill: Color(0x5C787880), separator: Color(0x99545458), shadow: Color(0x00000000));

  static double hairline(BuildContext c) => 1 / MediaQuery.devicePixelRatioOf(c);
  List<BoxShadow> floating(BuildContext c) => shadow.a == 0 ? const [] :
      [BoxShadow(color: shadow, blurRadius: 24, offset: const Offset(0, 8))];  // always black

  @override DsLayers copyWith() => this;
  @override DsLayers lerp(DsLayers? o, double t) => this;
}
```

Mapping to existing tokens, so brand and generated files stay the source of truth: `elevatedSurface` is added as a new semantic token (`globalBackgroundElevatedFill`) in `ds_semantic.g.dart` source (`design/variables.json`). Dark values use the Apple approximations; I'd keep the current `#0A0A0C` base if you prefer it over pure black (flag below). Accent stays the Amana brand colour; only the layering and shadow structure changes.

Shadow rules in code: `floating()` is the only shadow helper; `shadowDefault`, `shadowCard`, `shadowFocus` and all coloured `BoxShadow`s are deleted. Dark returns none.

## 5. Migration plan (by impact)

| # | Step | Files |
|---|---|---|
| 1 | Add `DsLayers`/`DsCorner` tokens and the `elevatedSurface` palette step; wire into `DsTheme` and the Material bridge (`surfaceTint` transparent, sheet/dialog themes) | ~6 |
| 2 | Layering fix: `DsList`, `DsFieldFrame`, `DsSegmentedControl`, `DsChip`, `DsForm`, `DsCalendar`, `kitCardDecoration` use `elevatedSurface` when inside `DsSheetScope`; delete `DsSheetScope.edge` borders | ~9 + page_kit |
| 3 | Kill glows: bottom nav, tab bar, `shadowFocus`; replace focus with accent ring or fill | 4 |
| 4 | Shadows: remove from in-content cards; black-only `floating()` for cart_peek, menus, sheets | ~25 |
| 5 | Borders: hairline helper, drop `Border.all` where fill contrast suffices | ~25 (41 sites) |
| 6 | Radius: `RoundedSuperellipseBorder`/`ClipRSuperellipse` in DS primitives first, then `StadiumBorder` pills, then features; concentric check on `DsList` rows and sheet children | ~30 DS + ~60 features |
| 7 | Sheets/dialogs: dialog radius 20, barrier 35% black, grabber check, `showAppDialog` wrapper, detents where useful, destructive in red | ~8 |
| 8 | Fold `app_theme.dart` hard-codes into tokens | ~3 |

Steps 1-4 fix both reported bugs and touch ~45 files, mostly in the design-system package.

## 6. Check in light and dark after the fix
Any `showDsSheet` content: country picker, discount, split payment, customer picker, debt action, shift action, FX rate, sale receipt, option/category pickers, user pickers, owner approval, sync confirm. Plus: login/PIN fields (focus state), bottom nav and tab bar (selected glow), Home cards, product rows, cart peek, receipt view, settings lists, printer settings, alert dialogs, action sheets, reports.

## Conflicts / decisions needed
1. Dark base: keep `#0A0A0C` or switch to Apple pure `#000000`.
2. The violet glow on active tab/nav is part of the current brand feel; I would drop the glow, keep the violet fill.
3. `RoundedSuperellipseBorder` on Skia (non-Impeller) falls back to approximated rounded rect; confirm Impeller is on for your iOS/Android targets.
4. Which theme is live, `dsThemeData` or `app_theme.dart`; I'll confirm before step 1.
