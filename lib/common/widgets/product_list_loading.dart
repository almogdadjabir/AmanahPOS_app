import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/widgets.dart';

/// Skeleton for the grouped product list while products load.
class ProductListLoading extends StatelessWidget {
  final int itemCount;

  const ProductListLoading({super.key, this.itemCount = 7});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return DsSkeletonScope(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsetsDirectional.fromSTEB(
          ds.space.md,
          0,
          ds.space.md,
          ds.space.xl,
        ),
        itemCount: itemCount,
        separatorBuilder: (_, _) => DsGap.v(ds.space.sm),
        itemBuilder: (_, _) => Row(
          spacing: ds.space.sm,
          children: [
            DsSkeleton(
              height: ds.space(40),
              width: ds.space(40),
              radius: ds.radius.md,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: ds.space.xs,
                children: [
                  DsSkeleton.line(width: ds.space(140)),
                  DsSkeleton.line(width: ds.space(80)),
                ],
              ),
            ),
            DsSkeleton.line(width: ds.space(44)),
          ],
        ),
      ),
    );
  }
}
