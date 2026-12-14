import 'package:flutter/material.dart';

import '../theme/ds_context.dart';
import '../theme/ds_layers.dart';
import 'ds_divider.dart';
import 'ds_pressable.dart';
import 'ds_sheet.dart';
import 'ds_text.dart';

/// An iOS action sheet: one card with an explanation and the action, and a
/// separate card to cancel. Resolves `true` only when the action is chosen.
Future<bool> showDsActionSheet(
  BuildContext context, {
  required String actionLabel,
  required String cancelLabel,
  String? message,
  bool isDestructive = false,
}) async {
  final chosen = await showDsSheet<bool>(
    context,
    builder: (sheetContext) {
      final ds = sheetContext.ds;
      void close(bool value) => Navigator.of(sheetContext).pop(value);

      Widget card(List<Widget> children) => Material(
        color: ds.color.globalBackgroundElevated,
        shape: DsShape.rounded(ds.radius.xl3),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      );

      Widget button(String label, Color color, bool value) => Semantics(
        button: true,
        child: DsPressable(
          onPressed: () => close(value),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: ds.space(56)),
            child: Center(
              heightFactor: 1,
              child: value
                  ? DsText.body(label, color: color, align: TextAlign.center)
                  : DsText.headline(label, color: color, align: TextAlign.center),
            ),
          ),
        ),
      );

      return SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.all(ds.space.xs),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: ds.space.xs,
            children: [
              card([
                if (message != null) ...[
                  Padding(
                    padding: EdgeInsets.all(ds.space.md),
                    child: DsText.footnote(
                      message,
                      color: ds.color.globalForegroundSecondary,
                      align: TextAlign.center,
                    ),
                  ),
                  const DsDivider(height: 1),
                ],
                button(
                  actionLabel,
                  isDestructive
                      ? ds.color.systemNegativeForegroundPrimary
                      : ds.brand.brandForegroundPrimary,
                  true,
                ),
              ]),
              card([button(cancelLabel, ds.brand.brandForegroundPrimary, false)]),
            ],
          ),
        ),
      );
    },
  );
  return chosen ?? false;
}
