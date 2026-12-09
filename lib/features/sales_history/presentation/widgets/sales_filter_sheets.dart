import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/responsive/adaptive_sheet.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_history_bloc.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/report_range_sheet.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sales_filter_bar.dart';
import 'package:flutter/material.dart' show DateTimeRange;
import 'package:flutter/widgets.dart';

/// Option menu sheet. Resolves with a 1-tuple so "All" (a null value)
/// differs from dismissed.
Future<({T value})?> _showOptions<T>(
  BuildContext context, {
  required String title,
  required List<(T, String)> options,
  required T selected,
}) {
  return showAdaptivePanel<({T value})>(
    context,
    builder: (sheetContext) =>
        _OptionList<T>(title: title, options: options, selected: selected),
  );
}

class _OptionList<T> extends StatelessWidget {
  final String title;
  final List<(T, String)> options;
  final T selected;

  const _OptionList({
    required this.title,
    required this.options,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return SingleChildScrollView(
      padding: EdgeInsets.all(ds.space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ds.space.sm,
        children: [
          DsText.headline(title, align: TextAlign.center),
          DsList(
            hasDivider: true,
            spacing: DsSpace.zero,
            children: [
              for (final (value, label) in options)
                DsListItem(
                  onTap: () => Navigator.of(context).pop((value: value)),
                  state: value == selected
                      ? DsListItemState.selected
                      : DsListItemState.normal,
                  trailing: DsListTrailing(
                    variant: DsListTrailingVariant.radio,
                    selected: value == selected,
                  ),
                  child: DsListText.oneLine(label),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Returns the new filters, or null when dismissed / unchanged.
Future<SalesHistoryFilters?> pickSalesDate(
  BuildContext context,
  SalesHistoryFilters filters,
) async {
  final tr = context.tr;
  final picked = await _showOptions<SalesDatePreset>(
    context,
    title: tr.shChipDate,
    selected: filters.date,
    options: [
      for (final p in SalesDatePreset.values) (p, salesDateLabel(context, p)),
    ],
  );
  if (picked == null || !context.mounted) return null;

  if (picked.value == SalesDatePreset.custom) {
    final range = await showReportRangeSheet(
      context,
      initial: filters.customFrom != null && filters.customTo != null
          ? DateTimeRange(start: filters.customFrom!, end: filters.customTo!)
          : null,
    );
    if (range == null) return null;
    return filters.copyWith(
      date: SalesDatePreset.custom,
      customFrom: range.start,
      customTo: range.end,
    );
  }
  if (picked.value == filters.date) return null;
  return filters.copyWith(date: picked.value);
}

Future<SalesHistoryFilters?> pickSalesPayment(
  BuildContext context,
  SalesHistoryFilters filters,
) async {
  final tr = context.tr;
  final picked = await _showOptions<String?>(
    context,
    title: tr.shChipPayment,
    selected: filters.payment,
    options: [
      (null, tr.shPayAll),
      ('cash', tr.shPayCash),
      ('bankak', tr.shPayBankak),
      ('card', tr.shPayCard),
    ],
  );
  if (picked == null || picked.value == filters.payment) return null;
  return picked.value == null
      ? filters.copyWith(clearPayment: true)
      : filters.copyWith(payment: picked.value);
}

Future<SalesHistoryFilters?> pickSalesStatus(
  BuildContext context,
  SalesHistoryFilters filters,
) async {
  final tr = context.tr;
  final picked = await _showOptions<String?>(
    context,
    title: tr.shChipStatus,
    selected: filters.status,
    options: [
      (null, tr.shStatusAll),
      ('completed', tr.shStatusCompleted),
      ('partial_refund', tr.shStatusPartial),
      ('refunded', tr.shStatusReturned),
      ('cancelled', tr.shStatusCancelled),
    ],
  );
  if (picked == null || picked.value == filters.status) return null;
  return picked.value == null
      ? filters.copyWith(clearStatus: true)
      : filters.copyWith(status: picked.value);
}
