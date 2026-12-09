# Package gaps to fill before screen conversion

Amana screens need these; Baraka's package has no equivalent. Each is added to `packages/amana_design_system` (token-driven, RTL-safe, tested), then converted screens use them.

1. `DsIcon(icon, {size, color})` - token-sized, directional-aware wrapper over the single Phosphor source (screens must not call `Icon(`).
2. `DsPage` - the pushed/tab page wrapper (Scaffold + `DsNavBarOverlay` + background), replacing every feature `Scaffold`/`AppBar`; variants: pushed (back button), tab root with large title, with bottom dock slot.
3. `DsLargeTitle` header for tab roots (Products, Stock, More) - scroll-collapsing, replaces `AppLargeTitle`.
4. `DsSwitch`, `DsCheckbox`, `DsRadio` (form controls).
5. `DsSwipeActions` (row swipe: Edit/Delete/Stock/Return/Receipt), replaces `AppSwipeActions`.
6. `DsFormGroup` / `DsFormRow` / `DsRowTextField` / `DsRowValue` / `DsSwitchRow` (inset-grouped settings forms), replaces `AppFormGroup`.
7. `DsDock` - bottom action dock (Charge button, Continue) safe-area aware.
8. `DsAmount` for SDG: currency suffix, tabular figures, RTL; build on `DsAmountText`.
9. `DsPhoneField` (country code + number) replacing `phone_number_field.dart`.
10. `DsEmptyState` / error view built on `DsStatusView`.
11. `DsConfirmSheet` (destructive confirm) on `DsSheet`.
12. `DsImageUploadBox`, `DsSectionHeader`, `DsStatTile` (reports/home), `DsPaymentTile` (Cash|Bankak) if screens show 3+ uses.

Order: 1, 2, 7, 5, 6, 4, 3 first (every screen needs them), the rest as the first converted groups ask for them.
