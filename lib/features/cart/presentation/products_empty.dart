import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:flutter/widgets.dart';

class ProductsEmpty extends StatelessWidget {
  const ProductsEmpty({super.key, required this.query});
  final String query;

  @override
  Widget build(BuildContext context) {
    final trimmed = query.trim();

    return DsEmptyView(
      icon: PhosphorIconsRegular.magnifyingGlass,
      title: context.tr.noProductsFound,
      message: trimmed.isEmpty
          ? context.tr.tryAnotherCategoryOrAddProducts
          : context.tr.nothingMatchesQuery(trimmed),
    );
  }
}
