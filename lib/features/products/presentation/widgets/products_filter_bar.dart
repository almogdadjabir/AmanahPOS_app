import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/features/category/data/models/responses/category_response_dto.dart';
import 'package:amana_pos/features/products/presentation/widgets/option_picker_sheet.dart';
import 'package:flutter/widgets.dart';

/// Values the chips row needs.
class ProductsFilterState {
  final String? categoryName;
  final bool inactiveOn;

  const ProductsFilterState({
    required this.categoryName,
    required this.inactiveOn,
  });
}

/// One horizontal row: Category menu and Inactive. Stock-level filtering
/// (low / out) lives in the Stock tab, not here.
class ProductsFilterBar extends StatelessWidget {
  final ProductsFilterState filters;
  final VoidCallback onCategory;
  final VoidCallback onInactive;

  const ProductsFilterBar({
    super.key,
    required this.filters,
    required this.onCategory,
    required this.onInactive,
  });

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;

    return ListView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.symmetric(
        horizontal: ds.space.md,
        vertical: ds.space.xs,
      ),
      children: [
        filters.categoryName != null
            ? DsChip.common(
                filters.categoryName!,
                selected: true,
                onTap: onCategory,
              )
            : DsChip.disclosure(tr.pcChipCategory, onTap: onCategory),
        DsGap.h(ds.space.xs),
        DsChip.common(
          tr.inactive,
          selected: filters.inactiveOn,
          onTap: onInactive,
        ),
      ],
    );
  }
}

/// Pinned header holding the chips row, on the page background.
class ProductsFilterHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final Color background;

  const ProductsFilterHeaderDelegate({
    required this.child,
    required this.background,
  });

  /// Height of the chips row: a design-system size (token sum).
  static const double extent = DsSpace.xl4 + DsSpace.md;

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return ColoredBox(color: background, child: child);
  }

  @override
  bool shouldRebuild(covariant ProductsFilterHeaderDelegate old) =>
      old.child != child || old.background != background;
}

/// Category menu: All categories plus one row per category, checkmark on the
/// current one. Resolves with the picked category id, `''` for All, or null
/// when dismissed.
Future<String?> showProductCategorySheet(
  BuildContext context, {
  required List<CategoryData> categories,
  required String? selectedId,
}) {
  final tr = context.tr;
  return showOptionPicker<String>(
    context,
    title: tr.pcChipCategory,
    selected: selectedId ?? '',
    options: [
      PickerOption(value: '', label: tr.pcAllCategories),
      for (final c in categories)
        if (c.id != null)
          PickerOption(
            value: c.id!,
            label: (c.name?.trim().isNotEmpty ?? false)
                ? c.name!.trim()
                : tr.category,
          ),
    ],
  );
}
