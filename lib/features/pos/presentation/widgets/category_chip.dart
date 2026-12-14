import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/widgets.dart';

/// A category pill. [DsChip] forces a single truncated line; a category
/// name must never be cut off, so this builds the same chip look natively
/// from tokens with full, un-ellipsized text instead.
class CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// false: one line, full name (the horizontal bar scrolls).
  /// true: shown in the expanded grid, where chips wrap onto new rows.
  final bool wrap;

  const CategoryChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.wrap = false,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final foreground = selected
        ? ds.color.globalForegroundOnAccent
        : ds.color.globalForegroundPrimary;

    return RepaintBoundary(
      child: Semantics(
        container: true,
        button: true,
        selected: selected,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: selected
                ? ds.brand.brandBackgroundPrimary
                : ds.color.globalBackgroundElevated,
            shape: StadiumBorder(
              side: BorderSide(
                color: ds.color.strokeHcOnlyDefault,
                width: DsLayers.hairline(context),
              ),
            ),
          ),
          child: DsPressable(
            onPressed: onTap,
            child: Padding(
              padding: EdgeInsetsDirectional.symmetric(
                horizontal: ds.space.sm,
                vertical: ds.space.xs,
              ),
              child: DsText.callout(
                label,
                color: foreground,
                maxLines: wrap ? null : 1,
                overflow: TextOverflow.visible,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
