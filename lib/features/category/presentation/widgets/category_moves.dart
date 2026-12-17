import 'package:amana_pos/core/offline/data/offline_local_cache.dart';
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

/// Puts every product in [categoryId] in ONE local write (all or nothing:
/// ProductService.moveToCategory). Returns the error, or null when all
/// moved; on an error nothing was moved.
Future<String?> moveProducts(List<String> productIds, String categoryId) async {
  final result = await getIt<ProductUseCase>().moveProducts(
    productIds,
    categoryId,
  );
  return result.getLeft().toNullable();
}
