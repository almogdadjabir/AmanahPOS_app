import 'package:amana_pos/core/offline/data/offline_local_cache.dart';
import 'package:amana_pos/features/products/data/model/request/update_product_request_dto.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/domain/usecases/product_usecase.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';

/// The active products of this phone, by name. [categoryId] limits the list
/// to one category.
Future<List<ProductData>> loadMovableProducts({String? categoryId}) =>
    getIt<OfflineLocalCache>().getProducts(
      categoryId: categoryId,
      isActive: true,
    );

/// Puts each product in [categoryId], one local write at a time. Returns the
/// first error, or null when all moved.
Future<String?> moveProducts(List<String> productIds, String categoryId) async {
  final useCase = getIt<ProductUseCase>();
  for (final id in productIds) {
    final result = await useCase.editProduct(
      id,
      UpdateProductRequestDto(category: categoryId),
    );
    final error = result.getLeft().toNullable();
    if (error != null) return error;
  }
  return null;
}
