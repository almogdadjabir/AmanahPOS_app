import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_swipe_actions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const tracked = ProductData(id: '1', trackInventory: true);
  const untracked = ProductData(id: '2', trackInventory: false);

  test('owner/manager on a shop: update stock and delete', () {
    expect(
      productSwipeKinds(tracked, isRestaurant: false, canEditCatalog: true),
      [ProductSwipeKind.updateStock, ProductSwipeKind.delete],
    );
  });

  test('cashier: update stock only, never delete', () {
    expect(
      productSwipeKinds(tracked, isRestaurant: false, canEditCatalog: false),
      [ProductSwipeKind.updateStock],
    );
  });

  test('restaurant or untracked product: no stock action', () {
    expect(
      productSwipeKinds(tracked, isRestaurant: true, canEditCatalog: true),
      [ProductSwipeKind.delete],
    );
    expect(
      productSwipeKinds(untracked, isRestaurant: false, canEditCatalog: true),
      [ProductSwipeKind.delete],
    );
  });

  test('nothing allowed: empty (row is not wrapped in a swipe)', () {
    expect(
      productSwipeKinds(untracked, isRestaurant: false, canEditCatalog: false),
      isEmpty,
    );
  });
}
