import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:flutter/material.dart';

/// Skeleton in the final layout: grouped rows, or grid tiles.
class ProductsSkeleton extends StatelessWidget {
  final bool grid;

  const ProductsSkeleton({super.key, this.grid = false});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    if (grid) {
      final gap = ds.space.sm;
      final width =
          (MediaQuery.sizeOf(context).width - ds.space.md * 2 - gap) / 2;
      return DsSkeletonScope(
        child: Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < 4; i++)
              DecoratedBox(
                decoration: ShapeDecoration(
                  color: ds.color.globalBackgroundElevated,
                  shape: DsShape.adaptive(
                    borderRadius: BorderRadius.circular(ds.radius.lg),
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.all(ds.space.xs),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DsSkeleton(
                        width: width - ds.space.lg,
                        height: (width - ds.space.lg) / 1.25,
                        radius: ds.radius.md,
                      ),
                      DsGap.v(ds.space.xs),
                      DsSkeleton.line(width: ds.space(90)),
                      DsGap.v(ds.space.xs2),
                      DsSkeleton.line(
                        width: ds.space(56),
                        height: ds.space(11),
                      ),
                      DsGap.v(ds.space.xs),
                      DsSkeleton.line(
                        width: ds.space(64),
                        height: ds.space(16),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return DsSkeletonScope(
      child: DsList(
        hasBackground: true,
        hasDivider: true,
        spacing: DsSpace.zero,
        children: [
          for (var i = 0; i < 6; i++)
            DsListItem(
              leading: DsSkeleton(
                width: ds.space(44),
                height: ds.space(44),
                radius: ds.radius.md,
              ),
              trailing: DsSkeleton.line(
                width: ds.space(44),
                height: ds.space(15),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DsSkeleton.line(width: ds.space(150), height: ds.space(15)),
                  DsGap.v(ds.space.xs),
                  DsSkeleton.line(width: ds.space(90), height: ds.space(11)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

enum ProductsStateTone { brand, danger }

/// Zero state: icon tile, title, one line, optional single action. [danger]
/// is the error variant (retry), [brand] the empty variant.
class ProductsStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;
  final ProductsStateTone tone;

  const ProductsStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
    this.tone = ProductsStateTone.brand,
  });

  @override
  Widget build(BuildContext context) {
    if (tone == ProductsStateTone.danger) {
      return DsErrorView(
        icon: icon,
        title: title,
        message: body,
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

/// "No matches" for a search or filter that hides every product. Shared by
/// every product list.
class ProductsNoMatches extends StatelessWidget {
  /// Clears the search and filters that hide the products; null = no action.
  final VoidCallback? onClear;

  const ProductsNoMatches({super.key, this.onClear});

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return DsEmptyView(
      icon: PhosphorIconsRegular.magnifyingGlass,
      title: tr.pcNoMatches,
      message: tr.pcNoMatchesBody,
      actionLabel: onClear == null ? null : tr.p3ClearFilters,
      onAction: onClear,
    );
  }
}
