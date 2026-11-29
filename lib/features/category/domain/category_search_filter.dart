import 'package:amana_pos/features/category/data/models/responses/category_response_dto.dart';

/// Type-ahead rule for category pickers: a case-insensitive "contains" over
/// the name. A blank [query] returns [categories] as is.
List<CategoryData> filterCategoriesBySearch(
  List<CategoryData> categories,
  String query,
) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return categories;
  return categories
      .where((c) => c.name?.toLowerCase().contains(needle) ?? false)
      .toList(growable: false);
}
