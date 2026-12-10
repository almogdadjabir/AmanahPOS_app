import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/widgets.dart';

/// What the user picked in [showSyncConfirmChoice].
enum SyncConfirmChoice { confirm, alternative, cancel }

/// A confirm sheet with an optional non-destructive alternative action shown
/// above the destructive one (e.g. "Send now" next to "Discard"). Dismissing
/// the sheet is [SyncConfirmChoice.cancel].
Future<SyncConfirmChoice> showSyncConfirmChoice(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  String? alternativeLabel,
}) async {
  final result = await showDsSheet<SyncConfirmChoice>(
    context,
    builder: (sheetContext) {
      final ds = sheetContext.ds;
      return Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: Padding(
          padding: EdgeInsets.all(ds.space.md),
          child: DsAlertDialog(
            title: title,
            description: message,
            isCentered: true,
            actions: [
              if (alternativeLabel != null)
                DsButton.secondary(
                  label: alternativeLabel,
                  onPressed: () => Navigator.of(
                    sheetContext,
                  ).pop(SyncConfirmChoice.alternative),
                ),
              DsButton.primary(
                label: confirmLabel,
                isDestructive: true,
                onPressed: () =>
                    Navigator.of(sheetContext).pop(SyncConfirmChoice.confirm),
              ),
              DsButton.neutral(
                label: cancelLabel,
                onPressed: () =>
                    Navigator.of(sheetContext).pop(SyncConfirmChoice.cancel),
              ),
            ],
          ),
        ),
      );
    },
  );
  return result ?? SyncConfirmChoice.cancel;
}
