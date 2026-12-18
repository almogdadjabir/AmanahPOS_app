import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/sales_history/data/models/sale_history_item.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:flutter/widgets.dart';

/// Sale is returnable from the Returns entry.
bool saleIsReturnable(SaleHistoryItem sale) => sale.canBeReturned;

/// One grouped-list row: payment tile, receipt number, "time · items ·
/// customer", amount, status pill, chevron.
class SaleRow extends StatelessWidget {
  final SaleHistoryItem sale;
  final bool pickMode;
  final VoidCallback? onTap;

  const SaleRow({
    super.key,
    required this.sale,
    this.pickMode = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;

    final dim = pickMode && !saleIsReturnable(sale);
    final customer = (sale.customerName?.trim().isNotEmpty ?? false)
        ? sale.customerName!.trim()
        : (sale.hasUnresolvedCustomer ? tr.shCustomer : tr.shWalkIn);
    final time = saleTime(sale.createdAt);

    final String subtitle;
    if (pickMode) {
      if (dim) {
        final notSynced =
            sale.isOfflinePending ||
            sale.status == SaleHistoryStatus.pending ||
            sale.status == SaleHistoryStatus.failed;
        subtitle =
            '$time · ${notSynced ? tr.rtNotSynced : tr.rtAlreadyReturned}';
      } else {
        subtitle = '$time · $customer';
      }
    } else {
      subtitle = '$time · ${tr.shItems(sale.items.length)} · $customer';
    }

    final pill = pickMode ? null : SaleStatusPill.forSale(context, sale);

    return DsPressable(
      onPressed: onTap,
      child: ColoredBox(
        color: ds.color.globalBackgroundElevated,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: ds.space(64)),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: ds.space.md,
              vertical: ds.space.xs,
            ),
            child: Row(
              spacing: ds.space.sm,
              children: [
                SalePaymentTile(method: sale.paymentMethod, dimmed: dim),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: DsText.body(
                          sale.shortRef,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DsText.footnote(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        color: ds.color.globalForegroundTertiary,
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  spacing: ds.space.xs2 / 2,
                  children: [
                    DsAmount(
                      value: saleNumber(sale.total),
                      unit: tr.shUnit,
                      size: DsAmountSize.body,
                      color: dim
                          ? ds.color.globalForegroundSecondary
                          : ds.color.globalForegroundPrimary,
                    ),
                    ?pill,
                  ],
                ),
                if (!dim)
                  DsIcon(
                    PhosphorIconsRegular.caretRight,
                    size: 16,
                    color: ds.color.globalForegroundDisabled,
                    mirrorInRtl: true,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Day header + inset grouped card of rows. Hairlines inset past the tile.
class SalesDayGroup extends StatelessWidget {
  final String label;
  final List<SaleHistoryItem> sales;
  final bool pickMode;
  final bool first;
  final ValueChanged<SaleHistoryItem> onTap;
  final List<DsSwipeAction> Function(SaleHistoryItem sale)? swipeActions;

  const SalesDayGroup({
    super.key,
    required this.label,
    required this.sales,
    required this.pickMode,
    required this.onTap,
    this.first = false,
    this.swipeActions,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final radius = BorderRadius.circular(ds.radius.lg);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            ds.space.md,
            first ? ds.space.xs2 : ds.space.lg,
            ds.space.md,
            ds.space.xs,
          ),
          child: DsText.footnote(
            label,
            color: ds.color.globalForegroundTertiary,
          ),
        ),
        DecoratedBox(
          decoration: ShapeDecoration(
            color: ds.color.globalBackgroundElevated,
            shape: DsShape.adaptive(borderRadius: radius),
          ),
          child: DsClip(
            borderRadius: radius,
            child: Column(
              children: [
                for (var i = 0; i < sales.length; i++) ...[
                  if (i > 0)
                    Padding(
                      padding: EdgeInsetsDirectional.only(start: ds.space(68)),
                      child: const DsDivider(),
                    ),
                  _wrap(
                    sales[i],
                    SaleRow(
                      key: ValueKey(sales[i].clientSaleId),
                      sale: sales[i],
                      pickMode: pickMode,
                      onTap: (pickMode && !saleIsReturnable(sales[i]))
                          ? null
                          : () => onTap(sales[i]),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _wrap(SaleHistoryItem sale, Widget row) {
    final actions = swipeActions?.call(sale);
    if (actions == null || actions.isEmpty) return row;
    return DsSwipeActions(actions: actions, child: row);
  }
}
