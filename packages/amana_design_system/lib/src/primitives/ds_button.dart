import 'package:flutter/widgets.dart';
import 'ds_plain_icon.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../generated/ds_primitives.g.dart';
import '../theme/ds_context.dart';
import '../theme/ds_layers.dart';
import '../theme/ds_effects.dart';
import 'ds_gap.dart';
import 'ds_pressable.dart';
import 'ds_spinner.dart';
import 'ds_text.dart';

enum DsButtonSize { lg, md }

enum DsIconPosition { leading, trailing }

enum _Variant { primary, secondary, neutral, ghost }

enum _Content { iconLabel, labelIcon, label, icon }

class DsButton extends StatelessWidget {
  const DsButton._({
    required this.onPressed,
    required _Variant variant,
    required this.label,
    required this.icon,
    required this.iconAsset,
    required this.semanticLabel,
    required this.iconPosition,
    required this.size,
    required this.isDestructive,
    required this.isElevated,
    required this.isLoading,
    this.isGreyWhenDisabled = false,
    this.isTight = false,
    this.minTouchTarget = false,
    super.key,
  }) : _variant = variant,
       assert(
         label != null || icon != null || iconAsset != null,
         'DsButton needs a label, an icon, or both',
       ),
       assert(icon == null || iconAsset == null, 'DsButton takes icon or iconAsset, not both'),
       assert(label != null || semanticLabel != null, 'Icon-only DsButton needs a semanticLabel'),
       assert(
         label == null || semanticLabel == null,
         'semanticLabel is only for icon-only DsButton; the label already names it',
       );

  const DsButton.primary({
    required VoidCallback? onPressed,
    String? label,
    IconData? icon,
    String? semanticLabel,
    DsIconPosition iconPosition = DsIconPosition.leading,
    DsButtonSize size = DsButtonSize.lg,
    bool isDestructive = false,
    bool isElevated = false,
    bool isLoading = false,
    bool isGreyWhenDisabled = false,
    bool isTight = false,
    Key? key,
  }) : this._(
         onPressed: onPressed,
         variant: _Variant.primary,
         label: label,
         icon: icon,
         iconAsset: null,
         semanticLabel: semanticLabel,
         iconPosition: iconPosition,
         size: size,
         isDestructive: isDestructive,
         isElevated: isElevated,
         isLoading: isLoading,
         isGreyWhenDisabled: isGreyWhenDisabled,
         isTight: isTight,
         key: key,
       );

  const DsButton.secondary({
    required VoidCallback? onPressed,
    String? label,
    IconData? icon,
    String? semanticLabel,
    DsIconPosition iconPosition = DsIconPosition.leading,
    DsButtonSize size = DsButtonSize.lg,
    bool isDestructive = false,
    bool isElevated = true,
    bool isLoading = false,
    Key? key,
  }) : this._(
         onPressed: onPressed,
         variant: _Variant.secondary,
         label: label,
         icon: icon,
         iconAsset: null,
         semanticLabel: semanticLabel,
         iconPosition: iconPosition,
         size: size,
         isDestructive: isDestructive,
         isElevated: isElevated,
         isLoading: isLoading,
         key: key,
       );

  const DsButton.neutral({
    required VoidCallback? onPressed,
    String? label,
    IconData? icon,
    String? iconAsset,
    String? semanticLabel,
    DsIconPosition iconPosition = DsIconPosition.leading,
    DsButtonSize size = DsButtonSize.lg,
    bool isDestructive = false,
    bool isElevated = false,
    bool isLoading = false,
    bool isTight = false,
    bool minTouchTarget = false,
    Key? key,
  }) : this._(
         onPressed: onPressed,
         variant: _Variant.neutral,
         label: label,
         icon: icon,
         iconAsset: iconAsset,
         semanticLabel: semanticLabel,
         iconPosition: iconPosition,
         size: size,
         isDestructive: isDestructive,
         isElevated: isElevated,
         isLoading: isLoading,
         isTight: isTight,
         minTouchTarget: minTouchTarget,
         key: key,
       );

  const DsButton.ghost({
    required VoidCallback onPressed,
    String? label,
    IconData? icon,
    String? semanticLabel,
    DsIconPosition iconPosition = DsIconPosition.leading,
    bool isDestructive = false,
    bool isLoading = false,
    Key? key,
  }) : this._(
         onPressed: onPressed,
         variant: _Variant.ghost,
         label: label,
         icon: icon,
         iconAsset: null,
         semanticLabel: semanticLabel,
         iconPosition: iconPosition,
         size: DsButtonSize.md,
         isDestructive: isDestructive,
         isElevated: false,
         isLoading: isLoading,
         key: key,
       );

  final VoidCallback? onPressed;
  final String? label;
  final IconData? icon;
  final String? iconAsset;
  final String? semanticLabel;
  final DsIconPosition iconPosition;
  final DsButtonSize size;
  final bool isDestructive;
  final bool isElevated;
  final bool isLoading;
  final bool isGreyWhenDisabled;
  final bool isTight;

  /// Floors an icon-only button at 48x48 (WCAG 2.2 target size). Opt-in so
  /// fixed-height chrome (the 44 nav bar toolbar) keeps its layout.
  final bool minTouchTarget;

  final _Variant _variant;

  static const double _lgHeight = 56;
  static const double _mdHeight = 44;

  /// Smallest tappable edge (WCAG 2.2 target size / Material 48dp). Icon-only
  /// buttons have no label to widen them, so they are floored at this.
  static const double _minTouch = 48;
  static const double _strokeWidth = 1;

  _Content get _content {
    if (label == null) return _Content.icon;
    if (icon == null && iconAsset == null) return _Content.label;
    return switch (iconPosition) {
      DsIconPosition.leading => _Content.iconLabel,
      DsIconPosition.trailing => _Content.labelIcon,
    };
  }

  _Metrics _metricsFor(DsTokens ds, _Content content) {
    final isGhost = _variant == _Variant.ghost;
    final base = switch (size) {
      DsButtonSize.lg => _lgHeight,
      DsButtonSize.md => _mdHeight,
    };
    // `ds.space` shrinks with the screen frame, so the floor is applied after
    // scaling: a narrow phone must not push the target under 48.
    final scaled = ds.space(base);
    final height = minTouchTarget && content == _Content.icon && scaled < _minTouch
        ? _minTouch
        : scaled;
    final (double edge, double labelEdge) = switch (size) {
      DsButtonSize.lg => (ds.space.xl, ds.space.xl2),
      DsButtonSize.md => (ds.space.sm, ds.space.md),
    };
    final padding = isGhost || (isTight && content != _Content.icon)
        ? EdgeInsetsDirectional.zero
        : switch (content) {
            _Content.iconLabel => EdgeInsetsDirectional.only(start: edge, end: labelEdge),
            _Content.labelIcon => EdgeInsetsDirectional.only(start: labelEdge, end: edge),
            _Content.label => EdgeInsetsDirectional.symmetric(horizontal: edge),
            _Content.icon => EdgeInsetsDirectional.zero,
          };
    final iconSize = switch (content) {
      _Content.icon when size == DsButtonSize.lg || isGhost => ds.space.xl3,
      _ => ds.space.xl,
    };
    return _Metrics(height: height, gap: ds.space.xs, padding: padding, iconSize: iconSize);
  }

  bool get _greyed => isGreyWhenDisabled && onPressed == null && !isLoading;

  _Palette _palette(DsTokens ds) {
    final c = ds.color;
    final b = ds.brand;
    if (_greyed) {
      return _Palette(
        background: c.globalForegroundDisabled,
        icon: c.globalForegroundOnAccent,
        label: c.globalForegroundOnAccent,
      );
    }
    return switch ((_variant, isDestructive)) {
      (_Variant.primary, false) => _Palette(
        background: b.brandBackgroundPrimary,
        icon: c.globalForegroundOnAccent,
        label: c.globalForegroundOnAccent,
      ),
      (_Variant.primary, true) => _Palette(
        background: c.systemNegativeBackgroundPrimary,
        icon: c.globalForegroundOnAccent,
        label: c.globalForegroundOnAccent,
      ),
      (_Variant.secondary, false) => _Palette(
        background: b.brandBackgroundSecondary,
        icon: b.brandForegroundPrimary,
        label: b.brandForegroundSecondary,
      ),
      (_Variant.secondary, true) => _Palette(
        background: c.systemNegativeBackgroundSecondary,
        icon: c.systemNegativeForegroundPrimary,
        label: c.systemNegativeForegroundSecondary,
      ),
      (_Variant.neutral, false) => _Palette(
        background: _neutralBackground(ds),
        icon: c.globalForegroundPrimary,
        label: c.globalForegroundPrimary,
      ),
      (_Variant.neutral, true) => _Palette(
        background: _neutralBackground(ds),
        icon: c.systemNegativeForegroundPrimary,
        label: c.systemNegativeForegroundSecondary,
      ),
      (_Variant.ghost, false) => _Palette(
        background: null,
        icon: b.brandForegroundPrimary,
        label: b.brandForegroundSecondary,
      ),
      (_Variant.ghost, true) => _Palette(
        background: null,
        icon: c.systemNegativeForegroundPrimary,
        label: c.systemNegativeForegroundSecondary,
      ),
    };
  }

  double get _disabledOpacity => _variant == _Variant.primary ? DsOpacity.o40 : DsOpacity.o30;

  Color _neutralBackground(DsTokens ds) {
    if (isElevated) return ds.color.globalBackgroundElevated;
    if (onPressed == null) return ds.color.globalForegroundInversePrimary;
    return ds.color.globalBackgroundMuted;
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final enabled = onPressed != null && !isLoading;
    final isGhost = _variant == _Variant.ghost;
    final palette = _palette(ds);
    final content = _content;
    final metrics = _metricsFor(ds, content);
    final label = this.label;

    final iconAsset = this.iconAsset;
    final iconWidget = icon != null
        ? DsPlainIcon(icon, size: metrics.iconSize, color: palette.icon)
        : iconAsset != null
        ? SvgPicture.asset(
            iconAsset,
            width: metrics.iconSize,
            height: metrics.iconSize,
            colorFilter: ColorFilter.mode(palette.icon, BlendMode.srcIn),
          )
        : null;
    final labelWidget = label == null
        ? null
        : Flexible(
            child: DsText.callout(
              label,
              color: palette.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          );
    final children = switch (content) {
      _Content.iconLabel => [iconWidget!, DsGap.h(metrics.gap), labelWidget!],
      _Content.labelIcon => [labelWidget!, DsGap.h(metrics.gap), iconWidget!],
      _Content.label => [labelWidget!],
      _Content.icon => [iconWidget!],
    };
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: children,
    );

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: DsPressable(
        onPressed: isLoading ? null : onPressed,
        child: Container(
          constraints: content == _Content.icon
              ? BoxConstraints.tightFor(width: metrics.height, height: metrics.height)
              : BoxConstraints(minHeight: metrics.height),
          padding: metrics.padding,
          foregroundDecoration: isGhost
              ? null
              : ShapeDecoration(
                  shape: StadiumBorder(
                    side: BorderSide(
                      color: ds.color.strokeHcOnlyDefault,
                      width: DsLayers.hairline(context),
                    ),
                  ),
                ),
          decoration: ShapeDecoration(
            color: palette.background,
            shadows: isElevated && enabled ? DsEffects.shadowDefault(ds.color.shadowDefault) : null,
            shape: StadiumBorder(),
          ),
          child: Opacity(
            opacity: enabled || isLoading || _greyed ? DsOpacity.o100 : _disabledOpacity,
            child: isLoading
                ? Stack(
                    alignment: Alignment.center,
                    children: [
                      Visibility(
                        visible: false,
                        maintainSize: true,
                        maintainAnimation: true,
                        maintainState: true,
                        maintainSemantics: true,
                        child: row,
                      ),
                      _spinner(metrics, palette),
                    ],
                  )
                : row,
          ),
        ),
      ),
    );
  }

  Widget _spinner(_Metrics metrics, _Palette palette) {
    return SizedBox.square(
      dimension: metrics.iconSize,
      child: DsSpinner(color: palette.label, strokeWidth: _strokeWidth * 2),
    );
  }
}

class _Metrics {
  const _Metrics({
    required this.height,
    required this.gap,
    required this.padding,
    required this.iconSize,
  });

  final double height;
  final double gap;
  final EdgeInsetsGeometry padding;
  final double iconSize;
}

class _Palette {
  const _Palette({required this.background, required this.icon, required this.label});

  final Color? background;
  final Color icon;
  final Color label;
}
