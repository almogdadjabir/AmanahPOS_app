import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:flutter/widgets.dart';

class ProductsNotFoundView extends StatelessWidget {
  final String query;

  const ProductsNotFoundView({super.key, required this.query});

  @override
  Widget build(BuildContext context) {
    final trimmedQuery = query.trim();
    final hasQuery = trimmedQuery.isNotEmpty;

    return RepaintBoundary(
      child: DsEmptyView(
        icon: PhosphorIconsRegular.archive,
        title: context.tr.noProductsFound,
        message: hasQuery
            ? context.tr.nothingMatchesQuery(trimmedQuery)
            : context.tr.tryAnotherCategoryOrAddProducts,
      ),
    );
  }
}
