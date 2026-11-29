import 'package:amana_pos/theme/app_spacing.dart';
import 'package:amana_pos/theme/app_theme_colors.dart';
import 'package:amana_pos/theme/phosphor_icons.dart';
import 'package:amana_pos/widgets/app_group.dart';
import 'package:amana_pos/widgets/pressable.dart';
import 'package:flutter/material.dart';

/// The one list inside a bottom sheet. Borderless and flat: rows sit directly
/// on the sheet surface, separated by hairlines. Use this instead of
/// [AppGroup] / hand-rolled cards inside any sheet.
///
/// Children are usually [AppSheetRow]s but may be any widget (for example an
/// inline "new item" row). [dividerIndent] insets the hairlines from the start
/// edge; use [AppSheetList.iconIndent] when every row has an icon tile.
class AppSheetList extends StatelessWidget {
  /// Divider inset that clears a leading [AppIconTile].
  static const double iconIndent = AppGroupRow.iconTileSize + AppDims.s3;

  final List<Widget> children;
  final double dividerIndent;

  const AppSheetList({
    super.key,
    required this.children,
    this.dividerIndent = 0,
  });

  @override
  Widget build(BuildContext context) {
    final divider = AppSheetDivider(indent: dividerIndent);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          children[i],
          if (i < children.length - 1) divider,
        ],
      ],
    );
  }
}

/// Hairline between sheet rows. Public so lazy lists (`ListView.separated`)
/// inside sheets use the same separator as [AppSheetList].
class AppSheetDivider extends StatelessWidget {
  final double indent;

  const AppSheetDivider({super.key, this.indent = 0});

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 0.5,
      indent: indent,
      endIndent: 0,
      color: context.appColors.border,
    );
  }
}

/// A row of [AppSheetList]: optional leading (icon tile or any widget), title,
/// optional subtitle, optional value / trailing, and a check mark when
/// [selected]. With a null [onTap] the row is static.
class AppSheetRow extends StatelessWidget {
  final String title;
  final String? subtitle;

  /// Custom leading widget; wins over [icon].
  final Widget? leading;
  final IconData? icon;
  final AppTint tint;

  /// Secondary text at the end (for example an amount).
  final String? value;
  final Color? valueColor;

  /// Pin numbers / phones to LTR inside RTL layouts.
  final TextDirection? subtitleTextDirection;
  final TextDirection? valueTextDirection;
  final Widget? trailing;
  final bool selected;
  final bool destructive;
  final bool haptic;
  final VoidCallback? onTap;

  const AppSheetRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.icon,
    this.tint = AppTint.brand,
    this.value,
    this.valueColor,
    this.subtitleTextDirection,
    this.valueTextDirection,
    this.trailing,
    this.selected = false,
    this.destructive = false,
    this.haptic = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
    final lead =
        leading ?? (icon != null ? AppIconTile(icon: icon!, tint: tint) : null);

    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppDims.s3),
        child: Row(
          children: [
            if (lead != null) ...[lead, const SizedBox(width: AppDims.s3)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyLarge!.copyWith(
                      color: destructive ? colors.danger : colors.textPrimary,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      textDirection: subtitleTextDirection,
                      style: text.bodySmall!.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (value != null) ...[
              const SizedBox(width: AppDims.s2),
              Text(
                value!,
                textDirection: valueTextDirection,
                style: text.bodyMedium!.copyWith(
                  color: valueColor ?? colors.textHint,
                ),
              ),
            ],
            if (trailing != null) ...[
              const SizedBox(width: AppDims.s2),
              trailing!,
            ],
            if (selected) ...[
              const SizedBox(width: AppDims.s2),
              Icon(PhosphorIconsRegular.check, size: 22, color: colors.primary),
            ],
          ],
        ),
      ),
    );

    return Semantics(
      selected: selected,
      child: onTap == null
          ? row
          : Pressable(onTap: onTap, scale: 1, haptic: haptic, child: row),
    );
  }
}
