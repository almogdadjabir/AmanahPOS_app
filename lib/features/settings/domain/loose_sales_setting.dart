import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Per-device switch for selling kg products by weight or by amount (the
/// dukan). Off by default: with it off nothing in the app changes.
abstract final class LooseSalesSetting {
  static const String _key = 'loose_sales_enabled';

  static final ValueNotifier<bool> enabled = ValueNotifier<bool>(false);

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    enabled.value = prefs.getBool(_key) ?? false;
  }

  static Future<void> set(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, value);
    enabled.value = value;
  }

  /// A loose product is a kg product while the setting is on.
  static bool isLoose(ProductData product) =>
      enabled.value && product.unit?.trim() == 'kg';
}
