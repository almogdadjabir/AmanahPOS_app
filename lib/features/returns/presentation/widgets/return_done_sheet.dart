import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/responsive/adaptive_sheet.dart';
import 'package:amana_pos/features/returns/data/models/responses/refund_response_dto.dart';
import 'package:amana_pos/features/sales_history/data/models/sale_history_item.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_detail/sale_detail_parts.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

/// "Return recorded": reference, amount, WhatsApp share, Done.
/// Resolves when the sheet closes by any route; the caller then leaves.
Future<void> showReturnDoneSheet(
  BuildContext context, {
  required RefundResponseDto result,
  required SaleHistoryItem sale,
  required String businessName,
}) {
  return showAdaptivePanel<void>(
    context,
    builder: (_) => _ReturnDoneSheet(
      result: result,
      sale: sale,
      businessName: businessName,
    ),
  );
}

class _ReturnDoneSheet extends StatelessWidget {
  final RefundResponseDto result;
  final SaleHistoryItem sale;
  final String businessName;

  const _ReturnDoneSheet({
    required this.result,
    required this.sale,
    required this.businessName,
  });

  String _text(BuildContext context) {
    final tr = context.tr;
    final now = DateTime.now();
    final sb = StringBuffer()
      ..writeln('${tr.returnReceipt} — AmanaPOS')
      ..writeln('${tr.ref}: ${result.safeRefundReference}')
      ..writeln('${tr.original}: ${sale.displayRef}')
      ..writeln('${tr.date}: ${saleWhen(context, now)}')
      ..writeln('─────────────────────────');
    for (final item in result.returnedItems ?? const <ReturnedItems>[]) {
      final name = item.productName?.trim() ?? tr.item;
      final qty = double.tryParse(item.quantity ?? '') ?? 0;
      final sub = double.tryParse(item.subtotal ?? '') ?? 0;
      sb.writeln('$name x${saleQty(qty)}  ${saleMoney(context, sub)}');
    }
    sb
      ..writeln('─────────────────────────')
      ..writeln(
        '${tr.refund}: ${saleMoney(context, result.refundTotalAsDouble)}',
      )
      ..writeln('${tr.method}: ${salePaymentName(context, sale.paymentMethod)}')
      ..writeln('─────────────────────────')
      ..writeln(businessName)
      ..writeln(tr.poweredByAmanaPOS);
    return sb.toString();
  }

  Future<void> _whatsapp(BuildContext context) async {
    final uri = Uri.parse(
      'https://wa.me/?text=${Uri.encodeComponent(_text(context))}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final bottom = MediaQuery.viewPaddingOf(context).bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        ds.space.md,
        ds.space.sm,
        ds.space.md,
        bottom + ds.space.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ds.space.sm,
        children: [
          Center(
            child: DsBeautifulIcon(
              PhosphorIconsBold.check,
              tone: DsBeautifulIconTone.positive,
              size: DsBeautifulIconSize.lg,
            ),
          ),
          DsText.title2(tr.rtDoneTitle, align: TextAlign.center),
          DsAmount(
            value: saleNumber(result.refundTotalAsDouble),
            unit: tr.shUnit,
            size: DsAmountSize.largeTitle,
            align: DsAmountAlign.center,
            singleLine: true,
          ),
          DsText.subheadline(
            tr.rtDoneBody,
            align: TextAlign.center,
            color: ds.color.globalForegroundSecondary,
          ),
          DsFormGroup(
            children: [
              SaleKvRow(
                label: tr.rtReference,
                value: result.safeRefundReference,
                numeric: true,
              ),
              SaleKvRow(
                label: tr.shReceipt,
                value: sale.displayRef,
                numeric: true,
              ),
              SaleKvRow(
                label: tr.shDate,
                value: saleWhen(context, DateTime.now()),
              ),
            ],
          ),
          DsButton.primary(
            label: tr.rtShareWhatsApp,
            icon: PhosphorIconsRegular.whatsappLogo,
            onPressed: () => _whatsapp(context),
          ),
          DsButton.neutral(
            label: tr.done,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
