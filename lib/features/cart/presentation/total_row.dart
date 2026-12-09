import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/utilities/format.dart';
import 'package:flutter/widgets.dart';

class TotalRow extends StatelessWidget {
  const TotalRow({
    super.key,
    required this.label,
    required this.value,
    this.isTotal = false,
  });

  final String label;
  final String value;
  final bool isTotal;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return DsAmountRow(
      label: label,
      value: value,
      unit: AppFormat.currency,
      size: isTotal ? DsAmountSize.title3 : DsAmountSize.body,
      color: isTotal
          ? ds.color.globalForegroundPrimary
          : ds.color.globalForegroundSecondary,
    );
  }
}
