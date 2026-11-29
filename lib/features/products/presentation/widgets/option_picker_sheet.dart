import 'package:amana_pos/core/responsive/adaptive_sheet.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/widgets/app_sheet.dart';
import 'package:amana_pos/widgets/app_sheet_list.dart';
import 'package:flutter/material.dart';

class PickerOption<T> {
  final T value;
  final String label;
  final String? hint;

  const PickerOption({required this.value, required this.label, this.hint});
}

/// Single-choice list sheet with a checkmark on the selected option. Returns
/// the picked value, or null when dismissed.
Future<T?> showOptionPicker<T>(
  BuildContext context, {
  required String title,
  required List<PickerOption<T>> options,
  required T? selected,
}) {
  return showAdaptivePanel<T>(
    context,
    showDragHandle: false,
    builder: (sheetContext) => AppSheet(
      title: title,
      maxHeightFactor: 0.8,
      trailingAction: AppSheetAction(
        label: context.tr.cancel,
        onTap: () => Navigator.of(sheetContext).pop(),
      ),
      child: _OptionList<T>(
        options: options,
        selected: selected,
        onPick: (value) => Navigator.of(sheetContext).pop(value),
      ),
    ),
  );
}

class _OptionList<T> extends StatelessWidget {
  final List<PickerOption<T>> options;
  final T? selected;
  final ValueChanged<T> onPick;

  const _OptionList({
    required this.options,
    required this.selected,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    return AppSheetList(
      children: [
        for (final option in options)
          AppSheetRow(
            title: option.label,
            subtitle: option.hint,
            selected: option.value == selected,
            onTap: () => onPick(option.value),
          ),
      ],
    );
  }
}
