import 'package:flutter/widgets.dart';
import 'ds_plain_icon.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme/ds_context.dart';
import '../theme/ds_layers.dart';
import 'ds_scope.dart';
import 'ds_text.dart';

class DsFieldFrame extends StatelessWidget {
  const DsFieldFrame({
    required this.child,
    required this.padding,
    required this.isElevated,
    required this.isFocused,
    required this.errorText,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool isElevated;
  final bool isFocused;
  final String? errorText;

  static const double _strokeWidth = 1;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final colors = ds.color;
    final error = errorText;
    final radius = BorderRadius.circular(error == null ? ds.radius.full : ds.radius.xl2);
    final ring = error == null
        ? ds.brand.brandForegroundPrimary
        : colors.systemNegativeForegroundPrimary;
    final inSheet = DsSheetScope.of(context);

    final hairline = DsLayers.hairline(context);
    // Focus: a 1.5px accent edge, no glow. Error recolours it. Otherwise the
    // field separates from its container by fill contrast, not a border.
    final edge = error != null
        ? colors.systemNegativeForegroundPrimary
        : isFocused
        ? ring
        : colors.strokeHcOnlyDefault;

    return Container(
      foregroundDecoration: ShapeDecoration(
        shape: DsShape.adaptive(
          borderRadius: radius,
          side: BorderSide(
            color: edge,
            width: error != null || isFocused ? _strokeWidth * 1.5 : hairline,
          ),
        ),
      ),
      decoration: ShapeDecoration(
        color: inSheet
            ? ds.layers.elevatedFill
            : isElevated
            ? colors.globalBackgroundElevated
            : colors.globalBackgroundBase,
        shape: DsShape.adaptive(borderRadius: radius),
      ),
      child: DsClip(
        borderRadius: radius,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(padding: padding, child: child),
            if (error != null)
              Semantics(
                container: true,
                liveRegion: true,
                child: ColoredBox(
                  color: colors.systemNegativeBackgroundPrimary,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: ds.space.xl, vertical: ds.space.xs2),
                    child: Row(
                      spacing: ds.space.sm,
                      children: [
                        DsPlainIcon(
                          PhosphorIconsFill.warning,
                          size: ds.space.xl,
                          color: colors.globalForegroundOnAccent,
                        ),
                        Expanded(
                          child: DsText.caption1(error, color: colors.globalForegroundOnAccent),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
