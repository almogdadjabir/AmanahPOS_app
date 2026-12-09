import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/widgets.dart';

/// Skeleton in the layout of the shops list.
class ShopsSkeleton extends StatelessWidget {
  final int rows;
  const ShopsSkeleton({super.key, this.rows = 3});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return DsSkeletonScope(
      child: DsList(
        hasBackground: true,
        hasDivider: true,
        children: [
          for (var i = 0; i < rows; i++)
            Padding(
              padding: EdgeInsets.symmetric(vertical: ds.space.sm),
              child: Row(
                spacing: ds.space.sm,
                children: [
                  DsSkeleton(
                    height: ds.space(44),
                    width: ds.space(44),
                    radius: ds.radius.md,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: ds.space.xs,
                      children: [
                        DsSkeleton.line(width: ds.space(120)),
                        DsSkeleton.line(width: ds.space(150)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
