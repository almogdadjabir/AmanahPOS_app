# Amana design-system conversion guide

Source of truth for converting `lib/` onto `packages/amana_design_system` (import `package:amana_design_system/amana_design_system.dart`). Reference app for style: `/Users/almogdadjabir/AndroidStudioProjects/social_wallet` (Baraka) and `barakaagent`. Read a few of their screens (`features/profile_menu/presentation/screens`, `common/presentation/widgets/pushed_tab_page.dart`) before starting.

## The rule

Everything visual comes from the design system. In a `build()`: `final ds = context.ds;` then

| Need | Use | Never |
|---|---|---|
| text | `DsText.title1/.headline/.body/.subheadline/...('x', color: ds.color...)` | `Text(`, `TextStyle(`, `fontSize`, `fontWeight` |
| colour | `ds.color.globalBackgroundBase`, `ds.color.globalForegroundPrimary`, `ds.color.systemNegativeForegroundPrimary`, `ds.brand.brandBackgroundPrimary`, accent families (`accentOrange...`, `accentViolet...`) | `Color(0x..)`, `Colors.x`, `context.appColors`, `AppColors` |
| spacing | `ds.space.md` / `ds.space(12)` (frame-scaled), `DsGap.h(..)/DsGap.v(..)` | `SizedBox(height: 12)`, `EdgeInsets.all(16)` literals |
| radius | `ds.radius.lg` / `ds.radius(10)` | `BorderRadius.circular(12)` literal |
| shadow | `DsEffects.shadowDefault(ds.color.shadowDefault)` | `BoxShadow(` with literals |
| icons | `DsIcon` / the package's Phosphor source (see package report) | `Icon(`, `Icons.x`, `lib/theme/phosphor_icons.dart` |
| buttons | `DsButton.*`, `DsTileButton`, `DsPill`, `DsBackButton` | `ElevatedButton`, `TextButton`, `InkWell`, `GestureDetector` (use `DsPressable`) |
| inputs | `DsTextInput`, `DsSearchField`, `DsOtpInput`, `DsPinField`, `DsKeypad` | `TextField`, `TextFormField` |
| lists/rows | `DsList` / `DsListHeader` / `DsSliverList` | `ListTile`, hand-made rows |
| sheets/dialogs | `DsSheet`, `DsAlertDialog` | `showModalBottomSheet`, `showDialog`, `AlertDialog` |
| feedback | `DsSkeleton`/`DsSkeletonScope`, `DsSpinner`, `DsDotLoader`, `DsStatusView`, `DsInlineAlert`, `GlobalSnackBar` (wraps DsNotification) | `CircularProgressIndicator`, `SnackBar` |
| chips/badges | `DsChip`, `DsBadge`, `DsPill`, `DsStatusBadge`, `DsSegmentedControl` | `Chip`, `FilterChip` |
| nav | `DsNavBar` + `DsNavBarOverlay` (pushed pages), `DsBottomNav` (tabs) | `AppBar`, `BottomNavigationBar` |
| motion | `DsMotion` tokens, `DsRise` | raw `.animate(`, literal `Duration(milliseconds: ..)` for UI motion |

Allowed raw Flutter: layout (`Row`, `Column`, `Stack`, `Expanded`, `Flexible`, `Padding`, `Align`, `Center`, `ListView`, `CustomScrollView`, slivers, `ClipRRect`, `DecoratedBox`/`Container` **with ds tokens only**), `Scaffold` ONLY inside a shared page wrapper (see below), `Navigator`, `MediaQuery`, `Hero`, gesture/Animation controllers. Page scaffolding goes through a wrapper widget in the package (`DsPage`/pushed-page pattern), never a bare `Scaffold` in a feature.

Keep: BLoC logic, repositories, routes, l10n keys (`AppLocalizations`), RTL behaviour (use `EdgeInsetsDirectional`, `AlignmentDirectional`, mirrored arrows). Strings still come from `AppLocalizations`; no hardcoded user-facing strings.

## Old app widget -> design system

`lib/widgets/*` and `lib/common/widgets/*` are being replaced; feature code must not import them. Map: `AppButton` -> `DsButton`; `AppSearchField` -> `DsSearchField`; `AppFilterChip` -> `DsChip.common`; `AppSegmented` -> `DsSegmentedControl`; `AppSheet`/`AppSheetList`/`AppConfirmSheet` -> `DsSheet`/`DsAlertDialog`; `AppAmount` -> `DsAmountText`; `AppFormGroup/Row` -> `DsList` rows + `DsTextInput`; `AppLargeTitle`/`AppNavBarOverlay`/`AppFloatingHeader` -> `DsNavBar`/`DsNavBarOverlay`; `AppSwipeActions` -> package swipe-actions component; `Pressable` -> `DsPressable`; `Shimmer`/skeletons -> `DsSkeleton`; `EmptyView`/`ErrorView` -> `DsStatusView`/`DsInlineAlert`; `BusinessAvatar` -> `DsAvatar`; `AmanaLogo` -> `DsLogoMark`. Gaps not covered by the package are listed in `docs/design-system/GAPS.md`: do NOT invent local widgets; add the item to your report, use the closest Ds* meanwhile, and the main session extends the package.

## Verification gate (must reach zero for your files)

`tool/ds_gate.sh <your folders>` prints violations per category. Zero everywhere except items you explicitly list as blocked by a package gap. Also `flutter analyze <your folders>` clean and existing tests for your feature green (update tests that reference deleted widgets; do not delete coverage).

## Process rules for forks

- Own only the folders you are assigned. Never edit `packages/`, `lib/l10n/*.arb`, `lib/theme/`, `lib/widgets/`, `pubspec.yaml`, routers outside your feature. If you need a new string, write it to `docs/design-system/new-strings-<feature>.txt` (key, en, ar) and use a clearly named getter you list in your report; the main session adds them.
- No git commands, no web builds, no `dart format` on folders (only on files you touched).
- Visual behaviour of each screen stays functionally identical (same flows, same data); the look is the Baraka-style design system.
- Finish with a report: files converted, gate results, blocked-by-gap list, tests run.
