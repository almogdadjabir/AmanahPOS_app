import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/pos/data/model/pos_cart_item.dart';
import 'package:amana_pos/features/receipt/presentation/receipt_view.dart';
import 'package:amana_pos/utilities/format.dart';
import 'package:flutter/widgets.dart';

class SaleReceiptSheet extends StatelessWidget {
  final String? receiptNumber;
  final String clientSaleId;
  final List<PosCartItem> items;
  final double total;
  final String paymentMethod;
  final bool isOffline;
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
        businessName: businessName,
        subtotal: subtotal,
        taxAmount: taxAmount,
        taxName: taxName,
        taxRateLabel: taxRateLabel,
        taxInclusive: taxInclusive,
      ),
    );
  }

  String get _paymentLabel => switch (paymentMethod) {
    'cash' => 'Cash',
    'bankak' => 'Bankak',
    'card' => 'Card',
    'split' => 'Split',
    'credit' => 'On account',
    'bank_transfer' => 'Bank Transfer',
    'mobile_wallet' => 'Mobile Wallet',
    _ => paymentMethod,
  };

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
      ),
      child: DsOverlay(
        title: isOffline ? tr.savedOffline : tr.saleComplete,
        actions: [
          DsButton.primary(
            label: tr.newSale,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
        child: SingleChildScrollView(
          padding: EdgeInsetsDirectional.symmetric(horizontal: ds.space.md),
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
                _paymentLabel,
                align: TextAlign.center,
                color: ds.color.globalForegroundTertiary,
              ),
              if (isOffline)
                DsInlineAlert.warning(
                  message:
                      'Real receipt number will be assigned once synced. '
                      'You can share this temporary reference now.',
                ),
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
