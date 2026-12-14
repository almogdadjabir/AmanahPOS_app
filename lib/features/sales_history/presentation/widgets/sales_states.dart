import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/widgets.dart';

/// Skeleton in the final layout: one day group of seven rows.
class SalesSkeleton extends StatelessWidget {
  const SalesSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return DsSkeletonScope(
      child: Padding(
        padding: EdgeInsets.only(top: ds.space(26)),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: ds.color.globalBackgroundElevated,
            shape: DsShape.adaptive(
              borderRadius: BorderRadius.circular(ds.radius.lg),
            ),
          ),
          child: Column(
            children: [
              for (var i = 0; i < 7; i++) ...[
                if (i > 0)
                  Padding(
                    padding: EdgeInsetsDirectional.only(start: ds.space(68)),
                    child: const DsDivider(),
                  ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: ds.space.md,
                    vertical: ds.space.xs,
                  ),
                  child: SizedBox(
                    height: ds.space(48),
                    child: Row(
                      spacing: ds.space.sm,
                      children: [
                        DsSkeleton(
                          width: ds.space(44),
                          height: ds.space(44),
                          radius: ds.radius.md,
                        ),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: ds.space.xs,
                            children: [
                              DsSkeleton.line(width: ds.space(110)),
                              DsSkeleton.line(width: ds.space(160)),
                            ],
                          ),
                        ),
                        DsSkeleton.line(width: ds.space(70)),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

enum SalesStateTone { brand, danger }

/// Empty / error card: icon, title, one line, one action.
class SalesStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;
  final SalesStateTone tone;

  const SalesStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
    this.tone = SalesStateTone.brand,
  });

  @override
  Widget build(BuildContext context) {
    final danger = tone == SalesStateTone.danger;
    return danger
        ? DsErrorView(
            title: title,
            message: body,
            retryLabel: actionLabel!,
            onRetry: onAction!,
            icon: icon,
          )
        : DsEmptyView(
            icon: icon,
            title: title,
            message: body,
            actionLabel: actionLabel,
            onAction: onAction,
          );
  }
}
