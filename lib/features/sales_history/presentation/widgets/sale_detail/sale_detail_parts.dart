import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/sales_history/data/models/sale_history_item.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:flutter/widgets.dart';

/// "Section" caption above a card.
class SaleSectionLabel extends StatelessWidget {
  final String text;
  final bool isFirst;

  const SaleSectionLabel(this.text, {super.key, this.isFirst = false});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        ds.space.md,
        isFirst ? ds.space.xs : ds.space.lg,
        ds.space.md,
        ds.space.xs,
      ),
      child: DsText.footnote(text, color: ds.color.globalForegroundTertiary),
    );
  }
}

/// One label / value row: value in secondary ink.
class SaleKvRow extends StatelessWidget {
  final String label;
  final String? value;
  final Widget? valueWidget;

  /// For codes and references, which always read left to right. Never for
  /// money: its currency has to follow the reading direction.
  final bool numeric;
  final bool bold;
  final bool danger;
  final VoidCallback? onTap;

  const SaleKvRow({
    super.key,
    required this.label,
    this.value,
    this.valueWidget,
    this.numeric = false,
    this.bold = false,
    this.danger = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final color = bold
        ? ds.color.globalForegroundPrimary
        : danger
        ? ds.color.systemNegativeForegroundPrimary
        : ds.color.globalForegroundSecondary;

    Widget v =
        valueWidget ??
        DsText.body(
          value ?? '',
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          align: TextAlign.end,
          color: color,
        );
    if (numeric && valueWidget == null) {
      v = Directionality(textDirection: TextDirection.ltr, child: v);
    }

    return DsFormRow(
      minHeight: 46,
      onTap: onTap,
      child: Row(
        spacing: ds.space.sm,
        children: [
          DsText.body(label),
          Expanded(
            child: Align(alignment: AlignmentDirectional.centerEnd, child: v),
          ),
        ],
      ),
    );
  }
}

/// Hero: payment tile, big amount, status pill, when.
class SaleDetailHero extends StatelessWidget {
  final SaleHistoryItem sale;

  const SaleDetailHero({super.key, required this.sale});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final pill =
        SaleStatusPill.forSale(context, sale) ??
        (sale.status == SaleHistoryStatus.cancelled
            ? SaleStatusPill(label: tr.shStatusCancelled)
            : SaleStatusPill.completed(context));

    return Padding(
      padding: EdgeInsets.only(top: ds.space.xs, bottom: ds.space.xs),
      child: Column(
        spacing: ds.space.xs,
        children: [
          SalePaymentTile(method: sale.paymentMethod, size: 56),
          DsAmount(
            value: saleNumber(sale.total),
            unit: tr.shUnit,
            size: DsAmountSize.largeTitle,
            align: DsAmountAlign.center,
            singleLine: true,
          ),
          pill,
          DsText.subheadline(
            saleWhen(context, sale.createdAt),
            color: ds.color.globalForegroundSecondary,
          ),
        ],
      ),
    );
  }
}

/// Info / error banner above the cards.
class SaleBanner extends StatelessWidget {
  final String text;
  final bool bad;

  const SaleBanner({super.key, required this.text, this.bad = false});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Padding(
      padding: EdgeInsets.only(bottom: ds.space.sm),
      child: bad
          ? DsInlineAlert.negative(message: text)
          : DsInlineAlert.info(message: text),
    );
  }
}

/// Items card: name, "qty × price · N returned", line total.
class SaleItemsCard extends StatelessWidget {
  final SaleHistoryItem sale;

  const SaleItemsCard({super.key, required this.sale});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;

    final rows = <Widget>[];
    for (final line in sale.items) {
      final name = line.productName.trim().isEmpty
          ? tr.product
          : line.productName.trim();
      final qtyPrice =
          '${String.fromCharCode(0x202A)}${saleQty(line.quantity)} × ${saleNumber(line.unitPrice)}${String.fromCharCode(0x202C)}';
      final returned = line.returnedQuantity > 0
          ? ' · ${tr.shLineReturned(saleQty(line.returnedQuantity))}'
          : '';
      rows.add(
        DsFormRow(
          minHeight: 58,
          child: Row(
            spacing: ds.space.sm,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DsText.callout(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    DsText.footnote(
                      '$qtyPrice$returned',
                      color: line.returnedQuantity > 0
                          ? ds.color.systemNegativeForegroundPrimary
                          : ds.color.globalForegroundTertiary,
                    ),
                  ],
                ),
              ),
              DsAmount(
                value: saleNumber(line.subtotal),
                size: DsAmountSize.body,
                singleLine: true,
              ),
            ],
          ),
        ),
      );
    }

    return DsFormGroup(children: rows);
  }
}

/// Subtotal, discount, tax, total, and net after returns.
class SaleTotalsCard extends StatelessWidget {
  final SaleHistoryItem sale;

  const SaleTotalsCard({super.key, required this.sale});

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final subtotal = sale.items.fold<double>(0, (a, l) => a + l.subtotal);
    final returned = sale.refundedTotal;
    final hasReturns = returned > 0;

    String? taxLabel;
    if (sale.taxAmount > 0) {
      final rate = formatTaxLabelRate(sale.taxRate);
      taxLabel = sale.taxInclusive
          ? tr.shTaxIncluded(rate)
          : (sale.taxRate > 0 ? '${tr.shTax} $rate%' : tr.shTax);
    }

    return DsFormGroup(
      children: [
        SaleKvRow(label: tr.shSubtotal, value: saleNumber(subtotal)),
        if (sale.discount > 0)
          SaleKvRow(
            label: tr.shDiscount,
            value: dsFigure(context, '−${saleNumber(sale.discount)}'),
          ),
        if (taxLabel != null)
          SaleKvRow(label: taxLabel, value: saleNumber(sale.taxAmount)),
        SaleKvRow(
          label: tr.shTotal,
          value: saleMoney(context, sale.total),
          bold: !hasReturns,
        ),
        if (hasReturns) ...[
          SaleKvRow(
            label: tr.shReturnedTotal,
            value: saleMoney(context, returned, sign: '−'),
          ),
          SaleKvRow(
            label: tr.shNet,
            value: saleMoney(context, sale.total - returned),
            bold: true,
          ),
        ],
      ],
    );
  }
}

String formatTaxLabelRate(double rate) =>
    rate % 1 == 0 ? rate.toInt().toString() : rate.toStringAsFixed(2);

/// What each payment method received, from the saved allocations only.
/// Credit is listed apart: it is owed, not collected. Nothing is guessed when
/// the allocations were not stored.
class SalePaymentBreakdownCard extends StatelessWidget {
  final SaleHistoryItem sale;

  const SalePaymentBreakdownCard({super.key, required this.sale});

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    if (sale.payments.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: ds.space.md),
        child: DsText.footnote(
          tr.shBreakdownMissing,
          color: ds.color.globalForegroundSecondary,
        ),
      );
    }
    final collected = sale.payments
        .where((p) => p.method != 'credit')
        .fold<double>(0, (a, p) => a + p.amount);
    return DsFormGroup(
      children: [
        for (final p in sale.payments)
          SaleKvRow(
            label: p.method == 'credit'
                ? tr.shOnAccountPart
                : salePaymentName(context, p.method),
            value: saleMoney(context, p.amount),
          ),
        SaleKvRow(
          label: tr.shReceivedLabel,
          value: saleMoney(context, collected),
          bold: true,
        ),
      ],
    );
  }
}

/// Returns made on this sale: reference, −amount, time.
class SaleRefundsCard extends StatelessWidget {
  final SaleHistoryItem sale;

  const SaleRefundsCard({super.key, required this.sale});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    return DsFormGroup(
      children: [
        for (final r in sale.refunds)
          DsFormRow(
            minHeight: 46,
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: ds.space.xs),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    spacing: ds.space.sm,
                    children: [
                      // The reference is a long id on the device that made it.
                      Expanded(
                        child: Directionality(
                          textDirection: TextDirection.ltr,
                          child: DsText.body(
                            r.reference,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      DsText.body(
                        saleMoney(context, r.total, sign: '−'),
                        color: r.isRejected
                            ? ds.color.globalForegroundTertiary
                            : ds.color.systemNegativeForegroundPrimary,
                      ),
                    ],
                  ),
                  DsText.footnote(
                    r.method.isEmpty
                        ? saleTime(r.createdAt)
                        : '${saleTime(r.createdAt)} · '
                              '${tr.shRefundVia(salePaymentName(context, r.method))}',
                    color: ds.color.globalForegroundTertiary,
                  ),
                  if (r.isPending || r.isRejected)
                    DsText.footnote(
                      r.isRejected
                          ? '${tr.shRefundRejected}'
                                '${(r.errorMessage ?? '').isEmpty ? '' : ': ${r.errorMessage}'}'
                          : tr.shRefundPending,
                      color: r.isRejected
                          ? ds.color.systemNegativeForegroundPrimary
                          : ds.color.globalForegroundTertiary,
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Copy glyph used next to the receipt reference.
const IconData kSaleCopyIcon = PhosphorIconsRegular.copy;
