import 'package:flutter/widgets.dart';
import 'ds_plain_icon.dart';

import '../theme/ds_context.dart';
import '../theme/ds_layers.dart';
import '../theme/ds_effects.dart';

enum DsBadgeType { info, positive, warning, negative, neutral, brand }

enum DsBadgeState { primary, secondary }

enum _Anatomy { large, text, count }

class DsBadge extends StatelessWidget {
  const DsBadge._({
    required _Anatomy anatomy,
    required this.type,
    required this.state,
    required this.label,
    required this.count,
    required this.icon,
    this.maxLines = 1,
    this.textAlign = TextAlign.start,
    super.key,
  }) : _anatomy = anatomy,
       assert(count == null || count >= 0, 'DsBadge.count needs a non-negative count');

  const DsBadge.large(
    String label, {
    required DsBadgeType type,
    IconData? icon,
    DsBadgeState state = DsBadgeState.primary,
    int? maxLines = 1,
    TextAlign textAlign = TextAlign.start,
    Key? key,
  }) : this._(
         anatomy: _Anatomy.large,
         type: type,
         state: state,
         label: label,
         count: null,
         icon: icon,
         maxLines: maxLines,
         textAlign: textAlign,
         key: key,
       );

  const DsBadge.largeBasic(String label, {IconData? icon, Key? key})
    : this._(
        anatomy: _Anatomy.large,
        type: null,
        state: DsBadgeState.primary,
        label: label,
        count: null,
        icon: icon,
        key: key,
      );

  const DsBadge.text(
    String label, {
    required DsBadgeType type,
    DsBadgeState state = DsBadgeState.primary,
    Key? key,
  }) : this._(
         anatomy: _Anatomy.text,
         type: type,
         state: state,
         label: label,
         count: null,
         icon: null,
         key: key,
       );

  const DsBadge.textBasic(String label, {Key? key})
    : this._(
        anatomy: _Anatomy.text,
        type: null,
        state: DsBadgeState.primary,
        label: label,
        count: null,
        icon: null,
        key: key,
      );

  const DsBadge.count(
    int count, {
    required DsBadgeType type,
    DsBadgeState state = DsBadgeState.primary,
    Key? key,
  }) : this._(
         anatomy: _Anatomy.count,
         type: type,
         state: state,
         label: null,
         count: count,
         icon: null,
         key: key,
       );

  const DsBadge.countBasic(int count, {Key? key})
    : this._(
        anatomy: _Anatomy.count,
        type: null,
        state: DsBadgeState.primary,
        label: null,
        count: count,
        icon: null,
        key: key,
      );

  final DsBadgeType? type;
  final DsBadgeState state;
  final String? label;
  final int? count;
  final IconData? icon;
  final int? maxLines;
  final TextAlign textAlign;
  final _Anatomy _anatomy;

  static const double _iconSize = 24;
  static const int _maxCount = 99;

  static const List<FontFeature> _figures = [
    FontFeature.liningFigures(),
    FontFeature.tabularFigures(),
  ];

  static const List<FontFeature> _prose = [
    FontFeature('ss01'),
    FontFeature.slashedZero(),
    ..._figures,
  ];

  bool get _isLarge => _anatomy == _Anatomy.large;

  String get _countLabel => count! > _maxCount ? '$_maxCount+' : '$count';

  EdgeInsetsGeometry _padding(DsTokens ds) => switch (_anatomy) {
    _Anatomy.large => EdgeInsetsDirectional.only(
      start: ds.space.sm,
      end: ds.space.md,
      top: ds.space.xs,
      bottom: ds.space.xs,
    ),
    _Anatomy.text => EdgeInsets.symmetric(horizontal: ds.space.xs, vertical: ds.space.xs2),
    _Anatomy.count => EdgeInsets.all(ds.space.xs2),
  };

  _Palette _palette(DsTokens ds) {
    final c = ds.color;
    final b = ds.brand;
    final type = this.type;
    if (type == null) {
      return _Palette(
        background: c.globalBackgroundElevated,
        foreground: c.globalForegroundPrimary,
        hasShadow: true,
      );
    }
    return _Palette(
      background: switch ((state, type)) {
        (DsBadgeState.primary, DsBadgeType.info) => c.systemInfoBackgroundPrimary,
        (DsBadgeState.primary, DsBadgeType.positive) => c.systemPositiveBackgroundPrimary,
        (DsBadgeState.primary, DsBadgeType.warning) => c.systemWarningBackgroundPrimary,
        (DsBadgeState.primary, DsBadgeType.negative) => c.systemNegativeBackgroundPrimary,
        (DsBadgeState.primary, DsBadgeType.neutral) => c.globalForegroundSecondary,
        (DsBadgeState.primary, DsBadgeType.brand) => b.brandBackgroundPrimary,
        (DsBadgeState.secondary, DsBadgeType.info) => c.systemInfoBackgroundSecondary,
        (DsBadgeState.secondary, DsBadgeType.positive) => c.systemPositiveBackgroundSecondary,
        (DsBadgeState.secondary, DsBadgeType.warning) => c.systemWarningBackgroundSecondary,
        (DsBadgeState.secondary, DsBadgeType.negative) => c.systemNegativeBackgroundSecondary,
        (DsBadgeState.secondary, DsBadgeType.neutral) =>
          _isLarge ? c.globalForegroundInversePrimary : c.globalBackgroundBase,
        (DsBadgeState.secondary, DsBadgeType.brand) => b.brandBackgroundSecondary,
      },
      foreground: switch ((state, type)) {
        (DsBadgeState.primary, _) when !_isLarge => c.globalForegroundOnAccent,
        (DsBadgeState.primary, DsBadgeType.info) => c.systemInfoBackgroundSecondary,
        (DsBadgeState.primary, DsBadgeType.positive) => c.systemPositiveBackgroundSecondary,
        (DsBadgeState.primary, DsBadgeType.warning) => c.systemWarningBackgroundSecondary,
        (DsBadgeState.primary, DsBadgeType.brand) => b.brandBackgroundSecondary,
        (DsBadgeState.primary, DsBadgeType.negative || DsBadgeType.neutral) =>
          c.globalForegroundOnAccent,
        (DsBadgeState.secondary, DsBadgeType.info) =>
          _isLarge ? c.systemInfoForegroundSecondary : c.systemInfoForegroundPrimary,
        (DsBadgeState.secondary, DsBadgeType.positive) =>
          _isLarge ? c.systemPositiveForegroundSecondary : c.systemPositiveForegroundPrimary,
        (DsBadgeState.secondary, DsBadgeType.warning) =>
          _isLarge ? c.systemWarningForegroundSecondary : c.systemWarningForegroundPrimary,
        (DsBadgeState.secondary, DsBadgeType.negative) =>
          _isLarge ? c.systemNegativeForegroundSecondary : c.systemNegativeForegroundPrimary,
        (DsBadgeState.secondary, DsBadgeType.neutral) => c.globalForegroundPrimary,
        (DsBadgeState.secondary, DsBadgeType.brand) =>
          _isLarge ? b.brandForegroundSecondary : b.brandForegroundPrimary,
      },
      icon: state == DsBadgeState.primary && type == DsBadgeType.negative && _isLarge
          ? c.systemNegativeBackgroundSecondary
          : null,
      hasShadow: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final palette = _palette(ds);
    final radius = BorderRadius.circular(_isLarge ? ds.radius.xl2 : ds.radius.full);
    final style = (_isLarge ? ds.text.body : ds.text.caption2).copyWith(
      color: palette.foreground,
      fontFeatures: _isLarge ? _prose : _figures,
    );

    return Semantics(
      container: true,
      label: label ?? _countLabel,
      excludeSemantics: true,
      child: Container(
        padding: _padding(ds),
        constraints: _anatomy == _Anatomy.count
            ? BoxConstraints(minWidth: style.fontSize! * style.height! + 2 * ds.space.xs2)
            : null,
        decoration: ShapeDecoration(
          color: palette.background,
          shadows: palette.hasShadow ? DsEffects.shadowDefault(ds.color.shadowDefault) : null,
          shape: DsShape.adaptive(borderRadius: radius),
        ),
        foregroundDecoration: _isLarge
            ? ShapeDecoration(
                shape: DsShape.adaptive(
                  borderRadius: radius,
                  side: BorderSide(
                    color: ds.color.strokeHcOnlyDefault,
                    width: DsLayers.hairline(context),
                  ),
                ),
              )
            : null,
        child: _content(ds, style, palette.icon ?? palette.foreground),
      ),
    );
  }

  Widget _content(DsTokens ds, TextStyle style, Color iconColor) {
    if (_anatomy == _Anatomy.count) {
      return Text(_countLabel, style: style, maxLines: 1, textAlign: TextAlign.center);
    }
    final text = Text(
      label!,
      style: style,
      maxLines: maxLines,
      textAlign: textAlign,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      textWidthBasis: maxLines == 1 ? TextWidthBasis.parent : TextWidthBasis.longestLine,
    );
    if (_anatomy == _Anatomy.text) return text;
    final icon = this.icon;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: ds.space.xs,
      children: [
        if (icon != null) DsPlainIcon(icon, size: _iconSize, color: iconColor),
        Flexible(child: text),
      ],
    );
  }
}

class _Palette {
  const _Palette({
    required this.background,
    required this.foreground,
    required this.hasShadow,
    this.icon,
  });

  final Color background;
  final Color foreground;
  final Color? icon;
  final bool hasShadow;
}
