import 'package:flutter/widgets.dart';
import 'ds_plain_icon.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme/ds_context.dart';
import '../theme/ds_effects.dart';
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

    return Container(
      // Focus has no border of its own: the resting hairline stays exactly
      // as it is, and the soft glow below is the only focus indicator. Error
      // is the one state that still recolours this line, so a mistake reads
      // even with the glow off (e.g. no elevation). Painted after the child
      // so it is never covered by the child's own fill.
      foregroundDecoration: BoxDecoration(
        border: Border.all(
          color: error != null
              ? colors.systemNegativeForegroundPrimary
              : inSheet
              ? DsSheetScope.edge(context).color
              : colors.strokeHcOnlyDefault,
          width: _strokeWidth,
        ),
        borderRadius: radius,
      ),
      decoration: BoxDecoration(
        color: isElevated ? colors.globalBackgroundElevated : colors.globalBackgroundBase,
        borderRadius: radius,
        // A soft glow reads as emphasis without a second hard edge.
        boxShadow: isElevated
            ? (isFocused
                  ? DsEffects.shadowFocus(ring)
                  : inSheet
                  ? null
                  : DsEffects.shadowDefault(colors.shadowDefault))
            : null,
      ),
      child: ClipRRect(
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
