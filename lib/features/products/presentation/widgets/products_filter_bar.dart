import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/responsive/adaptive_sheet.dart';
import 'package:amana_pos/features/category/data/models/responses/category_response_dto.dart';
import 'package:amana_pos/theme/app_spacing.dart';
import 'package:amana_pos/widgets/app_filter_chip.dart';
import 'package:amana_pos/widgets/app_sheet.dart';
import 'package:amana_pos/widgets/app_sheet_list.dart';
import 'package:flutter/material.dart';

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

    return SizedBox(
      height: 54,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          horizontal: AppDims.s4,
          vertical: 10,
        ),
        children: [
          AppFilterChip(
            label: filters.categoryName ?? tr.pcChipCategory,
            selected: filters.categoryName != null,
            showCaret: true,
            onTap: onCategory,
          ),
          const SizedBox(width: AppDims.s2),
          AppFilterChip(
            label: tr.inactive,
            selected: filters.inactiveOn,
            onTap: onInactive,
          ),
        ],
      ),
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

  @override
  double get minExtent => 54;

  @override
  double get maxExtent => 54;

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
  return showAdaptivePanel<String>(
    context,
    showDragHandle: false,
    builder: (sheetContext) => AppSheet(
      title: sheetContext.tr.pcChipCategory,
      maxHeightFactor: 0.8,
      child: _CategoryList(categories: categories, selectedId: selectedId),
    ),
  );
}

class _CategoryList extends StatelessWidget {
  final List<CategoryData> categories;
  final String? selectedId;

  const _CategoryList({required this.categories, required this.selectedId});

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;

    Widget option(String label, String id, bool selected) => AppSheetRow(
      title: label,
      selected: selected,
      onTap: () => Navigator.of(context).pop(id),
    );

    return AppSheetList(
      children: [
        option(tr.pcAllCategories, '', selectedId == null),
        for (final c in categories)
          if (c.id != null)
            option(
              (c.name?.trim().isNotEmpty ?? false)
                  ? c.name!.trim()
                  : tr.category,
              c.id!,
              selectedId == c.id,
            ),
      ],
    );
  }
}
