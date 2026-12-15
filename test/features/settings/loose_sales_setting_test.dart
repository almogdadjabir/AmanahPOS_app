import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/settings/domain/loose_sales_setting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

ProductData _p(String? unit) =>
    ProductData(id: '1', name: 'Milk', unit: unit, isActive: true);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LooseSalesSetting.enabled.value = false;
  });

  test('default is off', () async {
    await LooseSalesSetting.load();
    expect(LooseSalesSetting.enabled.value, isFalse);
  });

  test('set(true) persists and a fresh load reads it', () async {
    await LooseSalesSetting.set(true);
    LooseSalesSetting.enabled.value = false;
    await LooseSalesSetting.load();
    expect(LooseSalesSetting.enabled.value, isTrue);
  });

  test('isLoose needs the setting on and unit kg', () async {
    expect(LooseSalesSetting.isLoose(_p('kg')), isFalse);
    await LooseSalesSetting.set(true);
    expect(LooseSalesSetting.isLoose(_p('kg')), isTrue);
    expect(LooseSalesSetting.isLoose(_p(' kg ')), isTrue);
    expect(LooseSalesSetting.isLoose(_p('pcs')), isFalse);
    expect(LooseSalesSetting.isLoose(_p(null)), isFalse);
  });
}
