# Amana design-system: new components (screen-conversion API)

`import 'package:amana_design_system/amana_design_system.dart';` in every screen. Phosphor glyphs (`PhosphorIconsRegular/Bold/Fill`) are re-exported by this import; do not import `lib/theme/phosphor_icons.dart` (same class names, ambiguous). All sizes below are design-frame values scaled by `ds.space(..)`.

## DsIcon
`DsIcon(IconData icon, {double size = 24, Color? color, bool mirrorInRtl = false, String? semanticLabel, Key? key})`
Only way to draw a glyph. Colour defaults to `globalForegroundPrimary`. Phosphor icons flip in RTL on their own through Flutter; `DsIcon` normalises this: a glyph mirrors in RTL only when `mirrorInRtl: true` (arrows, carets, back/forward), never otherwise. No label means decorative (hidden from screen readers).

## DsPage (the only scaffold)
- `DsPage.pushed({required String title, required Widget child, String? subtitle, Widget? trailing, Widget? dock, VoidCallback? onBack, bool showTitle = true, bool resizeToAvoidBottomInset = true})` - back button (pops by default) + centred title on the blurred bar.
- `DsPage.tab({required String title, required Widget Function(BuildContext, ScrollController) bodyBuilder, String? subtitle, Widget? trailing, Widget? dock, bool resizeToAvoidBottomInset = true})` - tab root, no back button. Build your scroll view with the given controller and put a `DsLargeTitle` first; the bar title fades in once it scrolls away.

Content reads `MediaQuery.paddingOf(context).top` as the bar height (a `ListView` with default padding already clears it); with a `dock` the bottom padding is removed from the content. Never write `Scaffold`/`AppBar` in a feature.

## DsLargeTitle
`DsLargeTitle({required String title, String? subtitle, Widget? trailing})` - first child of a tab-root scroll view.

## DsDock
`DsDock({required Widget child, bool hasDivider = true})` - bottom action area (Charge, Continue, Save): hairline on top, pads for the home indicator. Pass as `dock:` of a `DsPage`, or place at the bottom of your own column. Typical child: `DsButton.primary(label: ..., onPressed: ...)`.

## DsSwipeActions
`DsSwipeActions({required Widget child, required List<DsSwipeAction> actions})` (use 1-2 actions, 84 wide each, at the end edge; mirrors in RTL; tap on an open row closes it; actions also exposed as screen-reader custom actions).
`DsSwipeAction({required String label, required IconData icon, required VoidCallback onPressed, DsSwipeTone tone = DsSwipeTone.brand})`, `enum DsSwipeTone { brand, info, positive, warning, negative, neutral }`.
Replaces `AppSwipeActions`: Edit = `info`/`brand`, Delete/Deactivate = `negative`, Stock = `positive`, Return = `warning`, Receipt = `neutral`.

## Forms (inset grouped, iOS Settings style)
- `DsFormGroup({required List<Widget> children, String? header, String? footer})` - rounded elevated card, hairlines inset from the start.
- `DsFormRow({required Widget child, String? label, double labelWidth = 104, VoidCallback? onTap, bool hasChevron = false, double minHeight = 52, CrossAxisAlignment crossAxisAlignment = center})` - label at the start, `child` fills; `crossAxisAlignment: start` for multi-line fields.
- `DsRowTextField({required TextEditingController controller, String? hint, FocusNode? focusNode, TextInputType? keyboardType, TextInputAction? textInputAction, ValueChanged<String>? onChanged, onSubmitted, List<TextInputFormatter>? inputFormatters, bool isNumeric = false, int maxLines = 1, String? suffix, TextCapitalization textCapitalization = sentences, String? semanticLabel})` - borderless; numeric = LTR, end-aligned, tabular figures.
- `DsRowValue(String text, {bool isPlaceholder = false, bool isNumeric = false, Widget? leading})` - value of a picker row.
- `DsSwitchRow({required String title, required bool value, required ValueChanged<bool>? onChanged, String? subtitle})`.
Maps from `AppFormGroup/AppFormRow/AppRowTextField/AppRowValue/AppSwitchRow` one-to-one (`numeric` became `isNumeric`, `chevron` became `hasChevron`, `placeholder` became `isPlaceholder`).

## Controls
`DsSwitch({required bool value, required ValueChanged<bool>? onChanged, String? semanticLabel})`, `DsCheckbox({required bool value, required ValueChanged<bool>? onChanged, String? semanticLabel})`, `DsRadio<T>({required T value, required T? groupValue, required ValueChanged<T>? onChanged, String? semanticLabel})`. 44pt tap targets, haptic tick, null `onChanged` = disabled (40% opacity).

## DsAmount (money)
`DsAmount({required String value, String? unit, DsAmountSize size = title2, Color? color, Color? unitColor, DsAmountAlign align = end, bool singleLine = false})`, `enum DsAmountSize { largeTitle, title1, title2, title3, headline, body, subheadline, footnote }`, `enum DsAmountAlign { start, center, end }`. Format the number outside (`value` is already "12,345.00"; `unit` is "SDG" / "ج.س"). Never ellipsizes: unit wraps, then the whole amount scales down; `singleLine` is safe in `IntrinsicHeight`. Digits always LTR; `align` follows the ambient direction.
`DsAmountRow({required String label, required String value, String? unit, DsAmountSize size = body, Color? color, double maxAmountFraction = 0.7})` - label (wraps) beside an amount.
Not built on `DsAmountText` (that one is the animated hero in a `FittedBox`; no wrap/measure logic); use `DsAmountText` only for a big animated keypad readout.

## Empty / error
`DsEmptyView({required IconData icon, required String title, String? message, String? actionLabel, VoidCallback? onAction, DsBeautifulIconTone tone = brand})`.
`DsErrorView({required String title, String? message, String? retryLabel, VoidCallback? onRetry, IconData icon = warningCircle})` full page; `DsErrorView.inline({required String title, String? message, String? retryLabel, VoidCallback? onRetry})` = a `DsInlineAlert.negative` banner above usable content.
(Named `*View` because `ds_list.dart` already has a `DsEmptyState` row variant.) For a full-bleed transaction result keep using `DsStatusView`.

## DsConfirmSheet
`Future<bool> showDsConfirmSheet(BuildContext context, {required String title, required String confirmLabel, required String cancelLabel, String? message, bool isDestructive = false})` - true only on confirm. `DsConfirmSheet({title, confirmLabel, cancelLabel, message, isDestructive})` is the body, for use inside `showDsSheet`.

## Still not covered (GAPS.md items 9, 12)
`DsPhoneField`, `DsImageUploadBox`, `DsSectionHeader`, `DsStatTile`, `DsPaymentTile`: add when the first converted group needs them.
