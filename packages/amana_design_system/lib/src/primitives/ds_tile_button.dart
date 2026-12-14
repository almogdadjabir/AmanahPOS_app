import 'package:flutter/widgets.dart';
import 'ds_plain_icon.dart';

import '../theme/ds_context.dart';
import '../theme/ds_layers.dart';
import '../theme/ds_effects.dart';
import 'ds_gap.dart';
import 'ds_pressable.dart';
import 'ds_text.dart';

enum _Type { primary, secondary }

enum DsTileTone { brand, info, inverse }

class DsTileButton extends StatelessWidget {
  const DsTileButton._({
    required this.onPressed,
    required _Type type,
    required this.label,
    required this.icon,
    required this.expand,
    this.tone = DsTileTone.brand,
    super.key,
  }) : _type = type;

  const DsTileButton.primary({
    required VoidCallback? onPressed,
    required String label,
    required IconData icon,
    bool expand = false,
    DsTileTone tone = DsTileTone.brand,
    Key? key,
  }) : this._(
         onPressed: onPressed,
         type: _Type.primary,
         label: label,
         icon: icon,
         expand: expand,
         tone: tone,
         key: key,
       );

  const DsTileButton.secondary({
    required VoidCallback? onPressed,
    required String label,
    required IconData icon,
    bool expand = false,
    Key? key,
  }) : this._(
         onPressed: onPressed,
         type: _Type.secondary,
         label: label,
         icon: icon,
         expand: expand,
         key: key,
       );

  final VoidCallback? onPressed;
  final String label;
  final IconData icon;
  final bool expand;
  final DsTileTone tone;

  final _Type _type;

  static const double _width = 70;
  static const double _iconSize = 36;
  static const double _topPadding = 6;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.color;
    final b = ds.brand;
    final (Color background, Color iconColor, Color labelColor) = switch ((_type, tone)) {
      (_Type.primary, DsTileTone.brand) => (
        b.brandBackgroundPrimary,
        c.globalForegroundOnAccent,
        c.globalForegroundOnAccent,
      ),
      (_Type.primary, DsTileTone.info) => (
        c.systemInfoBackgroundPrimary,
        c.globalForegroundOnAccent,
        c.globalForegroundOnAccent,
      ),
      (_Type.primary, DsTileTone.inverse) => (
        c.globalBackgroundInverseBase,
        c.globalForegroundInversePrimary,
        c.globalForegroundInversePrimary,
      ),
      (_Type.secondary, _) => (
        c.globalBackgroundElevated,
        b.brandBackgroundPrimary,
        c.globalForegroundPrimary,
      ),
    };

    return Semantics(
      container: true,
      button: true,
      enabled: onPressed != null,
      child: DsPressable(
        onPressed: onPressed,
        child: Container(
          width: expand ? null : ds.space(_width),
          padding: EdgeInsetsDirectional.only(
            top: ds.space(_topPadding),
            start: ds.space.xs,
            end: ds.space.xs,
            bottom: ds.space.xs,
          ),
          foregroundDecoration: ShapeDecoration(
            shape: DsShape.adaptive(
              borderRadius: BorderRadius.circular(ds.radius.md),
              side: BorderSide(color: c.strokeHcOnlyDefault, width: DsLayers.hairline(context)),
            ),
          ),
          decoration: ShapeDecoration(
            color: background,
            shadows: DsEffects.shadowDefault(c.shadowDefault),
            shape: DsShape.adaptive(borderRadius: BorderRadius.circular(ds.radius.md)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DsPlainIcon(icon, size: ds.space(_iconSize), color: iconColor),
              DsGap.v(ds.space.xs2),
              _Label(label, color: labelColor, oneLine: expand),
            ],
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.label, {required this.color, required this.oneLine});

  final String label;
  final Color color;
  final bool oneLine;

  static const double _minScale = 0.8;

  @override
  Widget build(BuildContext context) {
    if (!oneLine) return DsText.callout(label, color: color, align: TextAlign.center);

    return LayoutBuilder(
      builder: (context, constraints) => FittedBox(
        fit: BoxFit.scaleDown,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: constraints.maxWidth / _minScale),
          child: DsText.callout(
            label,
            color: color,
            align: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
