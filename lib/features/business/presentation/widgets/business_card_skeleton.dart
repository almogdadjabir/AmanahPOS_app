import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/widgets.dart';

class BusinessCardSkeleton extends StatelessWidget {
  const BusinessCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return DsSkeletonScope(
      child: Container(
        height: ds.space(88),
        padding: EdgeInsets.symmetric(horizontal: ds.space.sm),
        decoration: ShapeDecoration(
          color: ds.color.globalBackgroundElevated,
          shape: DsShape.adaptive(
            borderRadius: BorderRadius.circular(ds.radius.xl),
          ),
        ),
        child: Row(
          spacing: ds.space.sm,
          children: [
            DsSkeleton(
              height: ds.space(56),
              width: ds.space(56),
              radius: ds.radius.md,
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: ds.space.xs,
                children: [
                  DsSkeleton.line(width: ds.space(140)),
                  DsSkeleton.line(width: ds.space(90)),
                  DsSkeleton.line(width: ds.space(110)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
