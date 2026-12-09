import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:flutter/widgets.dart';

class PickerOption<T> {
  final T value;
  final String label;
  final String? hint;

  const PickerOption({required this.value, required this.label, this.hint});
}

/// Single-choice list sheet with a radio on the selected option. Returns the
/// picked value, or null when dismissed.
Future<T?> showOptionPicker<T>(
  BuildContext context, {
  required String title,
  required List<PickerOption<T>> options,
  required T? selected,
}) {
  return showDsSheet<T>(
    context,
    builder: (sheetContext) => DsOverlay(
      title: title,
      trailing: DsButton.neutral(
        onPressed: () => Navigator.of(sheetContext).pop(),
        icon: PhosphorIconsBold.x,
        semanticLabel: sheetContext.tr.cancel,
        size: DsButtonSize.md,
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: sheetContext.ds.space.md),
        child: DsList(
          hasDivider: true,
          children: [
            for (final option in options)
              DsListItem(
                onTap: () => Navigator.of(sheetContext).pop(option.value),
                trailing: DsListTrailing(
                  variant: DsListTrailingVariant.radio,
                  selected: option.value == selected,
                ),
                child: option.hint == null
                    ? DsListText.oneLine(option.label)
                    : DsListText.twoLine(
                        option.label,
                        twoLineType: DsListTextTwoLineType.labelText,
                        subtitle: option.hint,
                      ),
              ),
          ],
        ),
      ),
    ),
  );
}
