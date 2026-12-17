import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/features/category/data/models/responses/category_response_dto.dart';
import 'package:amana_pos/features/products/presentation/widgets/option_picker_sheet.dart';
import 'package:amana_pos/features/products/presentation/utils/catalog_view.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';

/// Values the chips row needs.
class ProductsFilterState {
  final String? categoryName;
  final bool inactiveOn;
  final ProductStockFilter stock;
  final ProductSort sort;

  const ProductsFilterState({
    required this.categoryName,
    required this.inactiveOn,
    this.stock = ProductStockFilter.all,
    this.sort = ProductSort.name,
  });
}

/// One horizontal row: Category menu and Inactive. Stock-level filtering
/// (low / out) lives in the Stock tab, not here.
class ProductsFilterBar extends StatelessWidget {
  final ProductsFilterState filters;
  final VoidCallback onCategory;
  final VoidCallback onInactive;

  /// Null hides the chip (restaurants track no stock).
  final VoidCallback? onStock;
  final VoidCallback? onSort;

  const ProductsFilterBar({
    super.key,
    required this.filters,
    required this.onCategory,
    required this.onInactive,
    this.onStock,
    this.onSort,
  });

  /// Height of the chips row: a design-system size (token sum).
  static const double _height = DsSpace.xl4 + DsSpace.md;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;

    return SizedBox(
      height: _height,
      child: ListView(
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
          if (onStock != null) ...[
            DsGap.h(ds.space.xs),
            filters.stock != ProductStockFilter.all
                ? DsChip.common(
                    productStockFilterLabel(tr, filters.stock),
                    selected: true,
                    onTap: onStock,
                  )
                : DsChip.disclosure(tr.p3Stock, onTap: onStock),
          ],
          if (onSort != null) ...[
            DsGap.h(ds.space.xs),
            filters.sort != ProductSort.name
                ? DsChip.common(
                    productSortLabel(tr, filters.sort),
                    selected: true,
                    onTap: onSort,
                  )
                : DsChip.disclosure(tr.p3Sort, onTap: onSort),
          ],
        ],
      ),
    );
  }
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

String productStockFilterLabel(AppLocalizations tr, ProductStockFilter f) =>
    switch (f) {
      ProductStockFilter.all => tr.p3StockAll,
      ProductStockFilter.low => tr.p3StockLow,
      ProductStockFilter.out => tr.p3StockOut,
      ProductStockFilter.untracked => tr.p3StockUntracked,
    };

String productSortLabel(AppLocalizations tr, ProductSort s) => switch (s) {
  ProductSort.name => tr.p3SortName,
  ProductSort.newest => tr.p3SortNewest,
  ProductSort.priceLow => tr.p3SortPriceLow,
  ProductSort.priceHigh => tr.p3SortPriceHigh,
  ProductSort.stockLow => tr.p3SortStockLow,
};

/// Stock-state menu. Resolves with the picked filter, null when dismissed.
Future<ProductStockFilter?> showProductStockSheet(
  BuildContext context, {
  required ProductStockFilter selected,
}) {
  final tr = context.tr;
  return showOptionPicker<ProductStockFilter>(
    context,
    title: tr.p3Stock,
    selected: selected,
    options: [
      for (final f in ProductStockFilter.values)
        PickerOption(value: f, label: productStockFilterLabel(tr, f)),
    ],
  );
}

/// Sort menu. Resolves with the picked order, null when dismissed.
Future<ProductSort?> showProductSortSheet(
  BuildContext context, {
  required ProductSort selected,
}) {
  final tr = context.tr;
  return showOptionPicker<ProductSort>(
    context,
    title: tr.p3Sort,
    selected: selected,
    options: [
      for (final o in ProductSort.values)
        PickerOption(value: o, label: productSortLabel(tr, o)),
    ],
  );
}
