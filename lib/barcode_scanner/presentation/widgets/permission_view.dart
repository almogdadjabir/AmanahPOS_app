import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/widgets.dart';

class PermissionView extends StatelessWidget {
  final String title;
  final String message;
  final String buttonText;
  final String secondaryButtonText;
  final VoidCallback onPressed;
  final VoidCallback onSecondaryPressed;

  const PermissionView({
    super.key,
    required this.title,
    required this.message,
    required this.buttonText,
    required this.secondaryButtonText,
    required this.onPressed,
    required this.onSecondaryPressed,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Center(
      child: Padding(
        padding: EdgeInsets.all(ds.space.md),
        child: DsAlertDialog(
          title: title,
          description: message,
          isCentered: true,
          art: DsBeautifulIcon(
            PhosphorIconsRegular.camera,
            tone: DsBeautifulIconTone.brand,
            size: DsBeautifulIconSize.lg,
          ),
          actions: [
            DsButton.primary(label: buttonText, onPressed: onPressed),
            DsButton.neutral(
              label: secondaryButtonText,
              onPressed: onSecondaryPressed,
            ),
          ],
        ),
      ),
    );
  }
}
