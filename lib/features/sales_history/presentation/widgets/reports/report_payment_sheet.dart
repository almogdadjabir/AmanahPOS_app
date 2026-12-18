import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/responsive/adaptive_sheet.dart';
import 'package:amana_pos/features/sales_history/data/models/sales_report_dto.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/report_text.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:flutter/widgets.dart';

/// Signed money text: a minus sign (U+2212) in front of a negative.
String signedMoney(BuildContext context, double v) =>
    dsFigure(context, '${v < 0 ? '\u2212' : ''}${saleNumber(v.abs())}');

/// What one payment method's figure is made of: received from sales, minus
/// what was refunded on it, equals the net. The sales list can only show the
/// first part, so the merchant sees the rest here.
/// Resolves true when the merchant wants the sales behind it.
Future<bool?> showReportPaymentSheet(
  BuildContext context, {
  required PaymentMethodBreakdown method,
  required String currency,
}) {
  return showAdaptivePanel<bool>(
    context,
    builder: (_) => _PaymentSheet(method: method, currency: currency),
  );
}

class _PaymentSheet extends StatelessWidget {
  const _PaymentSheet({required this.method, required this.currency});

  final PaymentMethodBreakdown method;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final unit = reportUnit(tr, currency);
    final isCredit = method.method == 'credit';
    Widget row(String label, String value, {bool strong = false}) => Padding(
      padding: EdgeInsets.symmetric(vertical: ds.space.xs2),
      child: Row(
        spacing: ds.space.xs,
        children: [
          Expanded(
            child: strong ? DsText.headline(label) : DsText.callout(label),
          ),
          strong ? DsText.headline(value) : DsText.callout(value),
        ],
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ds.space.sm,
      children: [
        DsText.headline(
          salePaymentName(context, method.method),
          align: TextAlign.center,
        ),
        DsText.footnote(
          tr.rpPayDetailTitle,
          align: TextAlign.center,
          color: ds.color.globalForegroundSecondary,
        ),
        Column(
          children: [
            row(
              tr.rpReceived,
              '${signedMoney(context, method.received)} $unit',
            ),
            if (method.refunded > 0)
              row(
                tr.rpRefundedLine,
                '${signedMoney(context, -method.refunded)} $unit',
              ),
            const DsDivider(),
            row(
              tr.rpNetMovement,
              '${signedMoney(context, method.amount)} $unit',
              strong: true,
            ),
          ],
        ),
        if (isCredit)
          DsText.footnote(
            tr.rpOnAccountNote,
            color: ds.color.globalForegroundSecondary,
          ),
        DsButton.primary(
          label: tr.rpSeeTheSales,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
  }
}
