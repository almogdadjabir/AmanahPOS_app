import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/motion/motion_route.dart';
import 'package:amana_pos/core/offline/presentation/widgets/offline_cached_image.dart';
import 'package:amana_pos/core/sync/catalog_sync_marks.dart';
import 'package:amana_pos/features/category/data/models/responses/category_response_dto.dart';
import 'package:amana_pos/features/category/presentation/bloc/category_bloc.dart';
import 'package:amana_pos/features/category/presentation/category_detail_screen.dart';
import 'package:amana_pos/features/category/presentation/category_form_screen.dart';
import 'package:amana_pos/features/sync/presentation/widgets/catalog_sync_pill.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

void openCategoryDetail(BuildContext context, CategoryData category) {
  FocusManager.instance.primaryFocus?.unfocus();
  final categoryBloc = context.read<CategoryBloc>();

  Navigator.of(context).push(
    motionPageRoute(
      BlocProvider.value(
        value: categoryBloc,
        child: CategoryDetailScreen(category: category),
      ),
    ),
  );
}

/// Grouped list of categories: tint tile, name, product count, chevron.
/// Swipe reveals Edit and Delete (owner/manager only: [canEdit]).
class CategoryListGroup extends StatelessWidget {
  final List<CategoryData> categories;
  final CatalogSyncMarks syncMarks;
  final bool canEdit;

  const CategoryListGroup({
    super.key,
    required this.categories,
    this.syncMarks = CatalogSyncMarks.none,
    this.canEdit = true,
  });

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;

    return DsList(
      hasBackground: true,
      hasDivider: true,
      spacing: DsSpace.zero,
      children: [
        for (var i = 0; i < categories.length; i++)
          if (canEdit)
            DsSwipeActions(
              actions: [
                DsSwipeAction(
                  label: tr.edit,
                  icon: PhosphorIconsRegular.pencilSimple,
                  tone: DsSwipeTone.brand,
                  onPressed: () =>
                      openCategoryForm(context, category: categories[i]),
                ),
                DsSwipeAction(
                  label: tr.delete,
                  icon: PhosphorIconsRegular.trash,
                  tone: DsSwipeTone.negative,
                  onPressed: () =>
                      confirmDeleteCategory(context, categories[i]),
                ),
              ],
              child: CategoryRow(
                key: ValueKey(categories[i].id ?? i),
                category: categories[i],
                syncMark: syncMarks.markOf(categories[i].id),
              ),
            )
          else
            CategoryRow(
              key: ValueKey(categories[i].id ?? i),
              category: categories[i],
              syncMark: syncMarks.markOf(categories[i].id),
            ),
      ],
    );
  }
}

class CategoryRow extends StatelessWidget {
  final CategoryData category;

  /// "Not synced" / "Sync failed" pill after the name.
  final CatalogSyncMark syncMark;

  const CategoryRow({
    super.key,
    required this.category,
    this.syncMark = CatalogSyncMark.synced,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;

    final isActive = category.isActive != false;
    final name = category.name?.trim();
    final count = category.productCount;
    final description = category.description?.trim();
    final subtitle = count != null
        ? tr.p3Products(count)
        : (description?.isNotEmpty == true ? description! : null);

    return DsListItem(
      onTap: () => openCategoryDetail(context, category),
      leading: CategoryThumb(category: category, isActive: isActive),
      trailing: const DsListTrailing(variant: DsListTrailingVariant.chevron),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: DsText.headline(
                  name?.isNotEmpty == true ? name! : tr.category,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  color: isActive
                      ? ds.color.globalForegroundPrimary
                      : ds.color.globalForegroundSecondary,
                ),
              ),
              if (!isActive) ...[
                DsGap.h(ds.space.xs),
                DsPill(
                  tr.inactive,
                  tone: DsPillTone.muted,
                  size: DsPillSize.sm,
                ),
              ],
              if (syncMark != CatalogSyncMark.synced) ...[
                DsGap.h(ds.space.xs),
                CatalogSyncPill(mark: syncMark),
              ],
            ],
          ),
          if (subtitle != null)
            DsText.footnote(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              color: ds.color.globalForegroundTertiary,
            ),
        ],
      ),
    );
  }
}

/// Category tile: its image (a staged, not yet uploaded pick shows first,
/// then the downloaded/served one), else the tinted stack icon. [size] is a
/// design-frame value.
class CategoryThumb extends StatelessWidget {
  final CategoryData category;
  final bool isActive;
  final double size;

  const CategoryThumb({
    super.key,
    required this.category,
    this.isActive = true,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final side = ds.space(size);
    final corner = BorderRadius.circular(ds.radius.md);
    final url = [category.thumbnailUrl, category.image]
        .map((u) => u?.trim())
        .firstWhere((u) => u != null && u.isNotEmpty, orElse: () => null);
    final id = category.id;
    final icon = Container(
      width: side,
      height: side,
      decoration: ShapeDecoration(
        color: isActive
            ? ds.brand.brandBackgroundSecondary
            : ds.color.globalBackgroundMuted,
        shape: DsShape.adaptive(borderRadius: corner),
      ),
      child: DsIcon(
        PhosphorIconsRegular.stack,
        size: size / 2,
        color: isActive
            ? ds.brand.brandForegroundPrimary
            : ds.color.globalForegroundDisabled,
      ),
    );
    if (url == null && (id == null || id.isEmpty)) return icon;
    return DsClip(
      borderRadius: corner,
      child: SizedBox(
        width: side,
        height: side,
        child: OfflineCachedImage(
          imageUrl: url,
          fit: BoxFit.cover,
          entityType: 'category',
          entityId: id,
          errorWidget: url == null ? icon : null,
        ),
      ),
    );
  }
}
