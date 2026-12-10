import 'package:flutter/material.dart';
import 'ds_plain_icon.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../generated/ds_primitives.g.dart';
import '../theme/ds_context.dart';
import '../theme/ds_strings.dart';
import 'ds_pressable.dart';
import 'ds_scope.dart';

class DsChip extends StatelessWidget {
  const DsChip.common(
    this.label, {
    this.leading,
    this.removeIcon,
    this.removeSemanticsLabel,
    this.selected = false,
    this.onTap,
    this.onRemove,
    this.muted = false,
    this.compact = false,
    this.outlined = false,
    super.key,
  }) : time = null,
       price = null,
       trailingIcon = null,
       _isTime = false,
       _isDisclosure = false;

  const DsChip.time(this.time, {required this.price, this.selected = false, this.onTap, super.key})
    : label = null,
      leading = null,
      removeIcon = null,
      removeSemanticsLabel = null,
      onRemove = null,
      trailingIcon = null,
      muted = false,
      compact = false,
      outlined = false,
      _isTime = true,
      _isDisclosure = false;

  const DsChip.disclosure(
    this.label, {
    this.trailingIcon = PhosphorIconsBold.caretDown,
    this.onTap,
    super.key,
  }) : time = null,
       price = null,
       leading = null,
       removeIcon = null,
       removeSemanticsLabel = null,
       onRemove = null,
       selected = false,
       muted = false,
       compact = false,
       outlined = false,
       _isTime = false,
       _isDisclosure = true;

  final String? label;
  final String? time;
  final String? price;
  final Widget? leading;
  final Widget? removeIcon;
  final String? removeSemanticsLabel;
  final bool selected;

  /// For a chip on a card: filled, where the page chip is white.
  final bool muted;

  /// As tall as a [DsChip.disclosure], for the two to sit in one row.
  final bool compact;

  /// A quiet filter chip: brand text on the surface; selected is shown by a
  /// ring and bold text instead of a brand fill.
  final bool outlined;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;
  final IconData? trailingIcon;
  final bool _isTime;
  final bool _isDisclosure;

  final double _iconSize = 24;

  static const List<FontFeature> _figures = [
    FontFeature.liningFigures(),
    FontFeature.tabularFigures(),
  ];

  static const List<FontFeature> _clock = [
    FontFeature('ss01'),
    FontFeature.slashedZero(),
    ..._figures,
  ];

  bool get _showRemove => selected && onRemove != null;

  EdgeInsetsDirectional _padding(DsTokens ds) => outlined
      ? EdgeInsetsDirectional.symmetric(
          horizontal: ds.space(14),
          vertical: ds.space.xs,
        )
      : compact
      ? EdgeInsetsDirectional.symmetric(horizontal: ds.space.sm)
      : _isTime
      ? EdgeInsetsDirectional.only(
          top: ds.space.xs2,
          bottom: ds.space.xs,
          start: ds.space.xs,
          end: ds.space.xs,
        )
      : EdgeInsetsDirectional.only(
          top: ds.space.sm,
          bottom: ds.space.sm,
          start: leading == null ? ds.space.md : ds.space.sm,
          end: _showRemove ? ds.space.sm : ds.space.md,
        );

  @override
  Widget build(BuildContext context) {
    if (_isDisclosure) return _disclosure(context);
    final ds = context.ds;
    final foreground = outlined
        ? (selected
              ? ds.color.globalForegroundPrimary
              : ds.brand.brandForegroundPrimary)
        : selected
        ? ds.color.globalForegroundOnAccent
        : ds.color.globalForegroundPrimary;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(_isTime ? ds.radius.md : ds.radius.full),
      side: outlined && selected
          ? BorderSide(color: ds.color.globalForegroundPrimary, width: 1.5)
          : !selected && DsSheetScope.of(context)
          ? DsSheetScope.edge(context)
          : BorderSide(color: ds.color.strokeHcOnlyDefault),
    );

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      child: Material(
        color: selected && !outlined
            ? ds.brand.brandBackgroundPrimary
            : muted
            ? ds.color.globalBackgroundMuted
            : ds.color.globalBackgroundElevated,
        shape: shape,
        child: InkWell(
          onTap: onTap,
          customBorder: shape,
          overlayColor: WidgetStatePropertyAll(foreground.withValues(alpha: DsOpacity.o10)),
          child: IconTheme(
            data: IconThemeData(size: _iconSize, color: foreground),
            child: Container(
              height: compact ? ds.space(36) : null,
              padding: _padding(ds),
              child: _isTime ? _time(ds, foreground) : _common(context, ds, foreground),
            ),
          ),
        ),
      ),
    );
  }

  Widget _common(BuildContext context, DsTokens ds, Color foreground) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: ds.space.xs,
    children: [
      if (leading != null) leading!,
      Flexible(
        child: Text(
          label!,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          style: (compact || outlined ? ds.text.subheadline : ds.text.callout)
              .copyWith(
            color: foreground,
            fontWeight: compact || (outlined && selected)
                ? FontWeight.w600
                : outlined
                ? FontWeight.w500
                : null,
            fontFeatures: _figures,
          ),
        ),
      ),
      if (_showRemove)
        Semantics(
          container: true,
          button: true,
          label: removeSemanticsLabel ?? DsStringsScope.of(context).remove,
          child: InkWell(
            onTap: onRemove,
            customBorder: const CircleBorder(),
            child:
                removeIcon ??
                DsPlainIcon(PhosphorIconsFill.xCircle, size: compact ? ds.space(18) : null),
          ),
        ),
    ],
  );

  Widget _disclosure(BuildContext context) {
    final ds = context.ds;
    final brand = ds.brand.brandForegroundPrimary;
    return Semantics(
      container: true,
      button: true,
      child: DsPressable(
        onPressed: onTap,
        child: Container(
          height: ds.space(36),
          padding: EdgeInsetsDirectional.only(start: ds.space.sm, end: ds.space.xs2),
          decoration: BoxDecoration(
            color: ds.color.globalBackgroundElevated,
            borderRadius: BorderRadius.circular(ds.radius.full),
            boxShadow: const [
              BoxShadow(color: Color(0x0D000000), offset: Offset(0, 1), blurRadius: 6),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: ds.space.xs,
            children: [
              Text(
                label!,
                maxLines: 1,
                softWrap: false,
                style: ds.text.subheadline.copyWith(color: brand, fontWeight: FontWeight.w600),
              ),
              Container(
                width: ds.space(24),
                height: ds.space(24),
                decoration: BoxDecoration(
                  color: ds.brand.brandBackgroundSecondary,
                  shape: BoxShape.circle,
                ),
                child: DsPlainIcon(
                  trailingIcon,
                  size: ds.space(12),
                  color: ds.brand.brandForegroundSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _time(DsTokens ds, Color foreground) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        time!,
        maxLines: 1,
        softWrap: false,
        style: ds.text.headline.copyWith(color: foreground, fontFeatures: _clock),
      ),
      Text(
        price!,
        maxLines: 1,
        softWrap: false,
        style: ds.text.caption2.copyWith(color: foreground, fontFeatures: _figures),
      ),
    ],
  );
}
