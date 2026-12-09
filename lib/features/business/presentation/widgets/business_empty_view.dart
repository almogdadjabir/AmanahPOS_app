import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/business/presentation/fancy_business_bottom_sheet.dart';
import 'package:flutter/widgets.dart';

class BusinessEmptyView extends StatelessWidget {
  const BusinessEmptyView({super.key});

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return DsEmptyView(
      icon: PhosphorIconsRegular.buildings,
      title: tr.noBusinessesYet,
      message: tr.createFirstBusinessToGetStarted,
      actionLabel: tr.addBusiness,
      onAction: () => FancyBusinessBottomSheet.show(context),
    );
  }
}
