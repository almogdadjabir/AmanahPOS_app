import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/pos/data/model/pos_cart_item.dart';
import 'package:amana_pos/features/pos/domain/sale.dart';
import 'package:amana_pos/features/receipt/presentation/receipt_format.dart';
import 'package:amana_pos/features/receipt/presentation/receipt_view.dart';
import 'package:amana_pos/features/shifts/domain/cash_expectation.dart';
import 'package:amana_pos/features/shifts/presentation/shift_format.dart';
import 'package:amana_pos/utilities/format.dart';
import 'package:flutter/widgets.dart';

class SaleReceiptSheet extends StatelessWidget {
  final String? receiptNumber;
  final String clientSaleId;
  final List<PosCartItem> items;
  final double total;
  final String paymentMethod;
  final bool isOffline;
  final BigInt? cashReceivedCents;
  final List<SalePaymentPart> splitParts;
  final String businessName;
  final double subtotal;
  final double taxAmount;
  final String taxName;
  final String taxRateLabel;
  final bool taxInclusive;

  const SaleReceiptSheet({
    super.key,
    required this.receiptNumber,
    required this.clientSaleId,
    required this.items,
    required this.total,
    required this.paymentMethod,
    required this.isOffline,
    this.cashReceivedCents,
    this.splitParts = const [],
    required this.businessName,
    this.subtotal = 0,
    this.taxAmount = 0,
    this.taxName = 'VAT',
    this.taxRateLabel = '0',
    this.taxInclusive = false,
  });

  static void show(
    BuildContext context, {
    required String? receiptNumber,
    required String clientSaleId,
    required List<PosCartItem> items,
    required double total,
    required String paymentMethod,
    required bool isOffline,
    BigInt? cashReceivedCents,
    List<SalePaymentPart> splitParts = const [],
    required String businessName,
    double subtotal = 0,
    double taxAmount = 0,
    String taxName = 'VAT',
    String taxRateLabel = '0',
    bool taxInclusive = false,
  }) {
    showDsSheet<void>(
      context,
      builder: (_) => SaleReceiptSheet(
        receiptNumber: receiptNumber,
        clientSaleId: clientSaleId,
        items: items,
        total: total,
        paymentMethod: paymentMethod,
        isOffline: isOffline,
        cashReceivedCents: cashReceivedCents,
        splitParts: splitParts,
        businessName: businessName,
        subtotal: subtotal,
        taxAmount: taxAmount,
        taxName: taxName,
        taxRateLabel: taxRateLabel,
        taxInclusive: taxInclusive,
      ),
    );
  }

  BigInt? get _change {
    final got = cashReceivedCents;
    if (got == null || paymentMethod != 'cash') return null;
    final due = Cents.parse(total.toStringAsFixed(2));
    return due == null || got < due ? null : got - due;
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
      ),
      child: DsOverlay(
        blurActions: true,
        title: isOffline ? tr.savedOffline : tr.saleComplete,
        actions: [
          DsButton.primary(
            label: tr.newSale,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
        child: Builder(
          builder: (context) => SingleChildScrollView(
            padding: EdgeInsetsDirectional.fromSTEB(
              ds.space.md,
              0,
              ds.space.md,
              MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: ds.space.xs,
              children: [
                Center(
                  child: isOffline
                      ? const DsBeautifulIcon(
                          PhosphorIconsRegular.wifiSlash,
                          tone: DsBeautifulIconTone.warning,
                          size: DsBeautifulIconSize.lg,
                        )
                      : const DsConfirmationBadge(
                          outcome: DsConfirmationOutcome.success,
                        ),
                ),
                DsGap.v(ds.space.xs),
                DsText.subheadline(
                  taxAmount > 0 && taxInclusive
                      ? tr.totalInclTax(taxName, taxRateLabel)
                      : tr.totalPaid,
                  align: TextAlign.center,
                  color: ds.color.globalForegroundTertiary,
                ),
                Center(child: _CountUpAmount(value: total)),
                DsText.footnote(
                  receiptMethod(tr, paymentMethod),
                  align: TextAlign.center,
                  color: ds.color.globalForegroundTertiary,
                ),
                if (paymentMethod == 'split')
                  for (final part in splitParts)
                    Row(
                      children: [
                        Expanded(
                          child: DsText.subheadline(
                            receiptMethod(tr, part.method),
                            color: ds.color.globalForegroundSecondary,
                          ),
                        ),
                        DsText.subheadline(
                          '${AppFormat.money(double.tryParse(part.amount) ?? 0)} ${tr.shUnit}',
                          color: ds.color.globalForegroundPrimary,
                        ),
                      ],
                    ),
                if (_change != null && _change! > BigInt.zero)
                  Row(
                    children: [
                      Expanded(
                        child: DsText.subheadline(
                          tr.ctChange,
                          color: ds.color.systemPositiveForegroundPrimary,
                          weight: 600,
                        ),
                      ),
                      DsText.title3(
                        '${shiftMoney(_change!)} ${tr.shUnit}',
                        color: ds.color.systemPositiveForegroundPrimary,
                      ),
                    ],
                  ),
                if (isOffline)
                  DsInlineAlert.warning(message: tr.saleOfflineReceiptNote),
                DsGap.v(ds.space.sm),
                ReceiptView(
                  saleId: clientSaleId,
                  showPaper: false,
                  autoPrint: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CountUpAmount extends StatelessWidget {
  const _CountUpAmount({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(milliseconds: 800),
      curve: DsMotion.fade,
      builder: (context, v, _) => DsAmount(
        value: AppFormat.money(v),
        unit: context.tr.shUnit,
        size: DsAmountSize.title1,
        align: DsAmountAlign.center,
      ),
    );
  }
}
