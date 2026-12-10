import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/widgets/page_kit.dart';
import 'package:amana_pos/features/notification/presentation/widgets/notification_row.dart';
import 'package:flutter/widgets.dart';

/// Skeleton in the final layout of the notification list.
class NotificationSkeleton extends StatelessWidget {
  final int rows;
  const NotificationSkeleton({super.key, this.rows = 5});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return DsSkeletonScope(
      child: KitCard(
        dividerStart: notificationTextStart,
        children: [
          for (var i = 0; i < rows; i++)
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                ds.space(notificationTextStart),
                ds.space(14),
                ds.space(16),
                ds.space(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DsSkeleton.line(width: ds.space(140)),
                  DsGap.v(ds.space.xs),
                  DsSkeleton.line(width: ds.space(270)),
                  DsGap.v(ds.space.xs),
                  DsSkeleton.line(width: ds.space(200)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
