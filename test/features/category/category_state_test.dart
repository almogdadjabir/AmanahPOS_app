import 'package:amana_pos/features/category/presentation/bloc/category_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const failed = CategoryState(
    productsStatus: CategoryProductsStatus.failure,
    productsError: 'boom',
  );

  test('copyWith keeps a stored products error unless told to clear it', () {
    expect(failed.copyWith(productsQuery: 'cola').productsError, 'boom');
  });

  test('clearProductsError drops the stored error', () {
    expect(failed.copyWith(clearProductsError: true).productsError, isNull);
  });
}
