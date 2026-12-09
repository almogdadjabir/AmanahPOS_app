import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/responsive/adaptive_sheet.dart';
import 'package:flutter/widgets.dart';
import 'package:permission_handler/permission_handler.dart';

Future<void> showPermissionRequiredSheet(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  await showAdaptivePanel<void>(
    context,
    builder: (sheetContext) {
      final ds = sheetContext.ds;

      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ds.space.md,
        children: [
          Center(
            child: DsBeautifulIcon(
              PhosphorIconsRegular.lock,
              tone: DsBeautifulIconTone.brand,
              size: DsBeautifulIconSize.lg,
            ),
          ),
          DsText.title3(title, align: TextAlign.center),
          DsText.callout(
            message,
            align: TextAlign.center,
            color: ds.color.globalForegroundSecondary,
          ),
          DsButton.primary(
            label: sheetContext.tr.prnOpenSettings,
            icon: PhosphorIconsRegular.gear,
            onPressed: () async {
              Navigator.of(sheetContext).pop();
              await openAppSettings();
            },
          ),
          DsButton.neutral(
            label: sheetContext.tr.pinBiometricNotNow,
            onPressed: () => Navigator.of(sheetContext).pop(),
          ),
        ],
      );
    },
  );
}
