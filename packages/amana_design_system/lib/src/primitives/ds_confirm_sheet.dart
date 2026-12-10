import 'package:flutter/widgets.dart';

import '../theme/ds_context.dart';
import 'ds_alert_dialog.dart';
import 'ds_button.dart';
import 'ds_sheet.dart';

/// Opens a confirm sheet and resolves `true` only when the user confirms;
/// dismissing or cancelling resolves `false`.
Future<bool> showDsConfirmSheet(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required String cancelLabel,
  String? message,
  bool isDestructive = false,
}) async {
  final confirmed = await showDsSheet<bool>(
    context,
    builder: (_) => DsConfirmSheet(
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      isDestructive: isDestructive,
    ),
  );
  return confirmed ?? false;
}

/// The sheet body of [showDsConfirmSheet]: a [DsAlertDialog] card with a
/// confirm and a cancel button, floating above the bottom safe area.
class DsConfirmSheet extends StatelessWidget {
  const DsConfirmSheet({
    required this.title,
    required this.confirmLabel,
    required this.cancelLabel,
    this.message,
    this.isDestructive = false,
    super.key,
  });

  final String title;
  final String? message;
  final String confirmLabel;
  final String cancelLabel;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Align(
      alignment: Alignment.bottomCenter,
      // Shrink to the card: a full-height root swallows taps above it.
      heightFactor: 1,
      child: Padding(
        padding: EdgeInsets.all(ds.space.md),
        child: DsAlertDialog(
          title: title,
          description: message,
          isCentered: true,
          actions: [
            DsButton.primary(
              label: confirmLabel,
              isDestructive: isDestructive,
              onPressed: () => Navigator.of(context).pop(true),
            ),
            DsButton.neutral(label: cancelLabel, onPressed: () => Navigator.of(context).pop(false)),
          ],
        ),
      ),
    );
  }
}
