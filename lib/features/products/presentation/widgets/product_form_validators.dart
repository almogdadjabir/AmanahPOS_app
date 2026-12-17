import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_design_system/amana_design_system.dart'
    show DsDecimalInputFormatter;
import 'package:flutter/widgets.dart';

class ProductFormValidators {
  ProductFormValidators._();

  /// Same shape the catalog write accepts (`ProductService`): up to 10 whole
  /// digits and 2 decimals, never negative, no exponent, no NaN / Infinity.
  static final RegExp _money = RegExp(r'^\d{1,10}(\.\d{1,2})?$');
  static final RegExp _quantity = RegExp(r'^\d{1,9}(\.\d{1,3})?$');

  /// [raw] as the ASCII money string to send (`12.5`), or null when it is
  /// not a valid amount. Arabic digits and `٫` are accepted.
  static String? parseMoney(String? raw) {
    final t = DsDecimalInputFormatter.normalize(raw?.trim() ?? '');
    return _money.hasMatch(t) ? t : null;
  }

  /// [raw] as an ASCII quantity (up to 3 decimals), or null.
  static String? parseQuantity(String? raw) {
    final t = DsDecimalInputFormatter.normalize(raw?.trim() ?? '');
    return _quantity.hasMatch(t) ? t : null;
  }

  /// [raw] as a whole number >= 0, or null.
  static String? parseWhole(String? raw) {
    final t = DsDecimalInputFormatter.normalize(raw?.trim() ?? '');
    return RegExp(r'^\d{1,9}$').hasMatch(t) ? t : null;
  }

  static String? name(BuildContext context, String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return context.tr.productNameRequired;
    }

    if (text.length < 2) {
      return context.tr.nameMustBeAtLeast2Characters;
    }

    return null;
  }

  static String? price(BuildContext context, String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return context.tr.priceRequired;
    }

    if (parseMoney(text) == null) {
      return context.tr.enterValidPrice;
    }

    return null;
  }

  static String? optionalPrice(BuildContext context, String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) return null;

    if (parseMoney(text) == null) {
      return context.tr.enterValidPrice;
    }

    return null;
  }
}
