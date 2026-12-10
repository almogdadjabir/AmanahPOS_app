import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/widgets.dart';

/// How a [SettingsRow] value is coloured.
enum SettingsValueTone { normal, positive, warning, muted }

/// Section header, rounded card of rows with hairlines, and an optional
/// footer, like iOS Settings.
class SettingsGroup extends StatelessWidget {
  final String? header;
  final String? footer;
  final List<Widget> children;

  const SettingsGroup({
    super.key,
    required this.children,
    this.header,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ds.space.xs,
      children: [
        DsList(
          header: header == null ? null : DsListHeader(title: header!),
          hasBackground: true,
          hasDivider: true,
          spacing: DsSpace.zero,
          children: children,
        ),
        if (footer != null)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: ds.space.sm),
            child: DsText.footnote(
              footer!,
              color: ds.color.globalForegroundTertiary,
            ),
          ),
      ],
    );
  }
}

/// One More row: icon tile, title, value and chevron at the end.
class SettingsRow extends StatelessWidget {
  /// Unique on its screen, so the colour alone finds the row.
  final DsIconTileTone tile;
  final IconData icon;
  final String title;

  /// Says in plain words what the row is for.
  final String? subtitle;
  final String? value;
  final SettingsValueTone valueTone;
  final bool dot;
  final Widget? trailing;
  final bool chevron;
  final VoidCallback? onTap;

  const SettingsRow({
    super.key,
    required this.tile,
    required this.icon,
    required this.title,
    this.subtitle,
    this.value,
    this.valueTone = SettingsValueTone.normal,
    this.dot = false,
    this.trailing,
    this.chevron = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final toneColor = switch (valueTone) {
      SettingsValueTone.normal => ds.color.globalForegroundSecondary,
      SettingsValueTone.positive => ds.color.systemPositiveForegroundPrimary,
      SettingsValueTone.warning => ds.color.systemWarningForegroundPrimary,
      SettingsValueTone.muted => ds.color.globalForegroundDisabled,
    };

    return DsListItem(
      onTap: onTap,
      minRowHeight: 52,
      leading: DsIconTile(icon, tone: tile),
      trailing:
          trailing ??
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: ds.space.xs,
            children: [
              if (dot)
                Container(
                  width: ds.space.xs,
                  height: ds.space.xs,
                  decoration: BoxDecoration(
                    color: toneColor,
                    shape: BoxShape.circle,
                  ),
                ),
              if (value != null)
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * 0.4,
                  ),
                  child: DsText.body(
                    value!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    color: dot ? ds.color.globalForegroundSecondary : toneColor,
                  ),
                ),
              if (chevron && onTap != null)
                DsIcon(
                  PhosphorIconsRegular.caretRight,
                  size: ds.space.md,
                  mirrorInRtl: true,
                  color: ds.color.globalForegroundDisabled,
                ),
            ],
          ),
      child: subtitle == null
          ? DsListText.oneLine(title)
          : DsListText.twoLine(
              title,
              twoLineType: DsListTextTwoLineType.labelText,
              subtitle: subtitle,
              subtitleMaxLines: 2,
            ),
    );
  }
}

/// One option of an inline single-choice group; the chosen one is ticked.
class SettingsChoiceRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  /// A picture for the choice; give both or neither.
  final IconData? icon;
  final DsIconTileTone? tile;

  const SettingsChoiceRow({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.icon,
    this.tile,
  });

  @override
  Widget build(BuildContext context) => DsListItem(
    onTap: onTap,
    minRowHeight: 52,
    leading: icon == null ? null : DsIconTile(icon!, tone: tile!),
    trailing: DsListTrailing(
      variant: DsListTrailingVariant.checkmark,
      selected: selected,
    ),
    child: subtitle == null
        ? DsListText.oneLine(title)
        : DsListText.twoLine(
            title,
            twoLineType: DsListTextTwoLineType.labelText,
            subtitle: subtitle,
          ),
  );
}

/// A destructive action alone in its card, in centred red (iOS Settings).
class SettingsDestructiveRow extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const SettingsDestructiveRow({
    super.key,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => DsList(
    hasBackground: true,
    spacing: DsSpace.zero,
    children: [
      DsListItem(
        onTap: onTap,
        minRowHeight: 52,
        child: SizedBox(
          width: double.infinity,
          child: DsText.body(
            label,
            align: TextAlign.center,
            color: context.ds.color.systemNegativeForegroundPrimary,
          ),
        ),
      ),
    ],
  );
}

/// Switch for a [SettingsRow] trailing slot.
class SettingsSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final String? semanticLabel;

  const SettingsSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) => DsSwitch(
    value: value,
    onChanged: onChanged,
    semanticLabel: semanticLabel,
  );
}

/// 44-high bar row for screens that still use the legacy nav overlay: back
/// button, optional trailing text action or [trailing] widget. New screens use
/// `DsPage`; this goes away once the last legacy overlay screen is converted.
class SettingsNavBar extends StatelessWidget {
  final VoidCallback? onBack;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool saving;

  /// Shown at the end of the bar (a Share button); [actionLabel] wins when
  /// both are given.
  final Widget? trailing;

  /// Kept so existing call sites compile; the back button carries no label.
  final String? backLabel;

  const SettingsNavBar({
    super.key,
    this.backLabel,
    this.onBack,
    this.actionLabel,
    this.onAction,
    this.saving = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return SizedBox(
      height: ds.space(44),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: ds.space.sm),
        child: Row(
          children: [
            DsBackButton(
              onPressed: onBack ?? () => Navigator.of(context).maybePop(),
            ),
            const Spacer(),
            if (actionLabel == null && trailing != null) trailing!,
            if (actionLabel != null)
              DsButton.primary(
                label: actionLabel,
                size: DsButtonSize.md,
                isLoading: saving,
                onPressed: onAction == null || saving ? null : onAction,
              ),
          ],
        ),
      ),
    );
  }
}
