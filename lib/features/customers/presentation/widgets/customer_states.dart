import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/widgets.dart';

enum CustomerStateTone { brand, danger }

/// Empty / error card: tinted tile, title, body, optional brand button.
class CustomerStateCard extends StatelessWidget {
  final IconData icon;
  final CustomerStateTone tone;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  const CustomerStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
    this.tone = CustomerStateTone.brand,
  });

  @override
  Widget build(BuildContext context) {
    final isDanger = tone == CustomerStateTone.danger;

    if (isDanger) {
      return DsErrorView(
        title: title,
        message: body,
        icon: icon,
        retryLabel: actionLabel,
        onRetry: onAction,
      );
    }

    return DsEmptyView(
      icon: icon,
      title: title,
      message: body,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }
}

/// Skeleton in the final layout of the customer list: round avatar, name
/// line (44%) and phone line (62%).
class CustomerSkeleton extends StatelessWidget {
  final int rows;
  const CustomerSkeleton({super.key, this.rows = 6});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return DsSkeletonScope(
      child: Container(
        decoration: ShapeDecoration(
          color: ds.color.globalBackgroundElevated,
          shape: DsShape.adaptive(
            borderRadius: BorderRadius.circular(ds.radius.xl3),
          ),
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
                  children: [
                    DsSkeleton.circle(size: ds.space(44)),
                    DsGap.h(ds.space.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DsSkeleton.line(width: ds.space(120)),
                          DsGap.v(ds.space.xs),
                          DsSkeleton.line(width: ds.space(170)),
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
