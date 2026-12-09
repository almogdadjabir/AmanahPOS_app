import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/barcode_scanner/presentation/widgets/camera_scanner_view.dart';
import 'package:flutter/widgets.dart';

/// Why there is no camera, and the one thing that fixes it. Closing is the
/// scanner's own close button, so there is no second one here.
class PermissionView extends StatelessWidget {
  final String title;
  final String message;
  final String buttonText;
  final VoidCallback onPressed;

  const PermissionView({
    super.key,
    required this.title,
    required this.message,
    required this.buttonText,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: ds.space.xl3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: ds.space.md,
          children: [
            DsBeautifulIcon(
              PhosphorIconsRegular.camera,
              tone: DsBeautifulIconTone.brand,
              size: DsBeautifulIconSize.lg,
            ),
            DsText.title2(
              title,
              align: TextAlign.center,
              color: scannerForeground,
            ),
            DsText.body(
              message,
              align: TextAlign.center,
              color: scannerForeground.withValues(alpha: DsOpacity.o60),
            ),
            DsButton.primary(label: buttonText, onPressed: onPressed),
          ],
        ),
      ),
    );
  }
}
