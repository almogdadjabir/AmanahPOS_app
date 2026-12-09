import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/widgets.dart';

enum CategoryStateTone { brand, danger }

/// Empty / error state: icon, title, one line of body, one action (none when
/// [actionLabel] or [onAction] is null, e.g. a cashier). [danger] is the
/// error variant. [secondaryAction] is kept for callers; the design system
/// picks the action style itself.
class CategoryStateCard extends StatelessWidget {
  final IconData icon;
  final CategoryStateTone tone;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool secondaryAction;

  const CategoryStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
    this.tone = CategoryStateTone.brand,
    this.secondaryAction = false,
  });

  @override
  Widget build(BuildContext context) {
    if (tone == CategoryStateTone.danger) {
      return DsErrorView(
        icon: icon,
        title: title,
        message: body,
        retryLabel: onAction == null ? null : actionLabel,
        onRetry: onAction,
      );
    }
    return DsEmptyView(
      icon: icon,
      title: title,
      message: body,
      actionLabel: onAction == null ? null : actionLabel,
      onAction: onAction,
    );
  }
}

/// Skeleton in the final layout of the category list.
class CategorySkeleton extends StatelessWidget {
  final int rows;
  const CategorySkeleton({super.key, this.rows = 6});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return DsSkeletonScope(
      child: DsList(
        hasBackground: true,
        hasDivider: true,
        spacing: DsSpace.zero,
        children: [
          for (var i = 0; i < rows; i++)
            DsListItem(
              leading: DsSkeleton(
                width: ds.space(44),
                height: ds.space(44),
                radius: ds.radius.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DsSkeleton.line(width: ds.space(120), height: ds.space(15)),
                  DsGap.v(ds.space.xs),
                  DsSkeleton.line(width: ds.space(150), height: ds.space(11)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
