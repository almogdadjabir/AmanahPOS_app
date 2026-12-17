import 'package:amana_pos/core/fx/fx_inputs.dart';
import 'package:amana_pos/features/products/data/model/request/add_product_request_dto.dart';
import 'package:amana_pos/features/products/data/model/request/update_product_request_dto.dart';
import 'package:amana_pos/features/products/domain/repositories/product_repository.dart';
import 'package:fpdart/fpdart.dart';

class ProductUseCase {
  final ProductRepository repository;

  ProductUseCase({required this.repository});

  Future<Either<String, String>> addProduct(
    AddProductRequestDto request, {
    String? initialQuantity,
    String? shopId,
    String? newCategoryName,
    FxProductInput? fx,
  }) => repository.addProduct(
    request,
    initialQuantity: initialQuantity,
    shopId: shopId,
    newCategoryName: newCategoryName,
    fx: fx,
  );

  Future<Either<String, Unit>> editProduct(
    String productId,
    UpdateProductRequestDto request, {
    FxProductInput? fx,
  }) => repository.editProduct(productId, request, fx: fx);

  Future<Either<String, int>> moveProducts(
    List<String> productIds,
    String categoryId,
  ) => repository.moveProducts(productIds, categoryId);

  Future<Either<String, Unit>> deleteProduct(String productId) =>
      repository.deleteProduct(productId);
}
