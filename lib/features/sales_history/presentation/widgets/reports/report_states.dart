import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:flutter/widgets.dart';

/// Pinned header holding the period chips, on the page background.
class ReportChipsHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final Color background;
  final double extent;

  const ReportChipsHeaderDelegate({
    required this.child,
    required this.background,
    required this.extent,
  });

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => ColoredBox(color: background, child: child);

  @override
  bool shouldRebuild(covariant ReportChipsHeaderDelegate old) =>
      old.child != child ||
      old.background != background ||
      old.extent != extent;
}

/// Loading placeholder in the final layout: hero, then two cards.
class ReportSkeleton extends StatelessWidget {
  const ReportSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return DsSkeletonScope(
      child: Column(
        spacing: ds.space.sm,
        children: [
          DsSkeleton(height: ds.space(178), radius: ds.radius.xl),
          DsSkeleton(height: ds.space(190), radius: ds.radius.lg),
          DsSkeleton(height: ds.space(150), radius: ds.radius.lg),
        ],
      ),
    );
  }
}

/// Empty and error card: icon, title, text, optional primary button.
class ReportMessageCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool danger;

  const ReportMessageCard({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
    this.danger = false,
  });

  /// "No sales in this period".
  factory ReportMessageCard.empty(BuildContext context) => ReportMessageCard(
    icon: PhosphorIconsRegular.chartBar,
    title: context.tr.rpEmptyTitle,
    body: context.tr.rpEmptyBody,
  );

  factory ReportMessageCard.error(
    BuildContext context, {
    required VoidCallback onRetry,
  }) => ReportMessageCard(
    icon: PhosphorIconsRegular.warningCircle,
    title: context.tr.rpErrorTitle,
    body: context.tr.rpReadErrorBody,
    actionLabel: context.tr.shTryAgain,
    onAction: onRetry,
    danger: true,
  );

  @override
  Widget build(BuildContext context) {
    if (danger) {
      return DsErrorView(
        title: title,
        message: body,
        retryLabel: actionLabel,
        onRetry: onAction,
        icon: icon,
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
