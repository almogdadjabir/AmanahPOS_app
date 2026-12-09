import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:flutter/widgets.dart';

class CategoryFormValidators {
  CategoryFormValidators._();

  static String? name(BuildContext context, String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return context.tr.categoryNameRequired;
    }

    if (text.length < 2) {
      return context.tr.nameMustBeAtLeast2Characters;
    }

    return null;
  }
}
