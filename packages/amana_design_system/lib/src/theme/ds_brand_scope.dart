import 'package:flutter/widgets.dart';

import '../generated/ds_brand.g.dart';

class DsBrandScope extends InheritedWidget {
  const DsBrandScope({required this.brand, required super.child, super.key});

  final DsBrand brand;

  static DsBrand of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DsBrandScope>()?.brand ?? DsBrand.amana;

  @override
  bool updateShouldNotify(DsBrandScope oldWidget) => brand != oldWidget.brand;
}
