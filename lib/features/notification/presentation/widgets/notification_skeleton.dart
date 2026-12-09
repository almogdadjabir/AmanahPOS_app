import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/widgets.dart';

/// Skeleton in the final layout of the notification list.
class NotificationSkeleton extends StatelessWidget {
  final int rows;
  const NotificationSkeleton({super.key, this.rows = 5});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return DsSkeletonScope(
      child: Container(
        decoration: BoxDecoration(
          color: ds.color.globalBackgroundElevated,
          borderRadius: BorderRadius.circular(ds.radius.xl3),
        ),
        child: Column(
          children: [
            for (var i = 0; i < rows; i++) ...[
              if (i > 0) const DsDivider(),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: ds.space.md,
                  vertical: ds.space.sm,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DsSkeleton(
                      height: ds.space(48),
                      width: ds.space(48),
                      radius: ds.radius.lg,
                    ),
                    DsGap.h(ds.space.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DsSkeleton.line(width: ds.space(140)),
                          DsGap.v(ds.space.xs),
                          DsSkeleton.line(width: ds.space(240)),
                          DsGap.v(ds.space.xs),
                          DsSkeleton.line(width: ds.space(180)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
