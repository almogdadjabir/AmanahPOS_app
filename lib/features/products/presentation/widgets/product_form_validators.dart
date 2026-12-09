import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:flutter/widgets.dart';

class ProductFormValidators {
  ProductFormValidators._();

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

    if (double.tryParse(text) == null) {
      return context.tr.enterValidPrice;
    }

    return null;
  }

  static String? optionalPrice(BuildContext context, String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) return null;

    if (double.tryParse(text) == null) {
      return context.tr.enterValidPrice;
    }

    return null;
  }
}
