import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:flutter/widgets.dart';

class RegistrationScreen extends StatelessWidget {
  const RegistrationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final title = context.tr.registrationTitle;
    return DsPage.pushed(
      title: title,
      child: Center(child: DsText.title2(title)),
    );
  }
}
