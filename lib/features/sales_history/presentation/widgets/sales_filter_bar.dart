import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_history_bloc.dart';
import 'package:flutter/widgets.dart';

String salesDateLabel(BuildContext context, SalesDatePreset p) {
  final tr = context.tr;
  return switch (p) {
    SalesDatePreset.any => tr.shDateAny,
    SalesDatePreset.today => tr.shDateToday,
    SalesDatePreset.yesterday => tr.shDateYesterday,
    SalesDatePreset.last7 => tr.shDateLast7,
    SalesDatePreset.month => tr.shDateMonth,
    SalesDatePreset.custom => tr.shDateCustom,
  };
}

String salesPaymentLabel(BuildContext context, String? p) {
  final tr = context.tr;
  return switch (p) {
    'cash' => tr.shPayCash,
    'bankak' => tr.shPayBankak,
    'card' => tr.shPayCard,
    _ => tr.shPayAll,
  };
}

String salesStatusLabel(BuildContext context, String? s) {
  final tr = context.tr;
  return switch (s) {
    'completed' => tr.shStatusCompleted,
    'partial_refund' => tr.shStatusPartial,
    'refunded' => tr.shStatusReturned,
    'cancelled' => tr.shStatusCancelled,
    _ => tr.shStatusAll,
  };
}

/// One horizontal row: Date, Payment, Status menus and the Not synced toggle.
class SalesFilterBar extends StatelessWidget {
  final SalesHistoryFilters filters;
  final int unsyncedCount;
  final bool showUnsynced;
  final VoidCallback onDate;
  final VoidCallback onPayment;
  final VoidCallback onStatus;
  final VoidCallback onUnsynced;

  const SalesFilterBar({
    super.key,
    required this.filters,
    required this.unsyncedCount,
    required this.showUnsynced,
    required this.onDate,
    required this.onPayment,
    required this.onStatus,
    required this.onUnsynced,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;

    Widget chip(String label, bool isSelected, VoidCallback onTap) => isSelected
        ? DsChip.common(label, selected: true, onTap: onTap)
        : DsChip.disclosure(label, onTap: onTap);

    return SizedBox(
      height: ds.space(54),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(
          horizontal: ds.space.md,
          vertical: ds.space.xs,
        ),
        children: [
          chip(
            filters.date == SalesDatePreset.any
                ? tr.shChipDate
                : salesDateLabel(context, filters.date),
            filters.date != SalesDatePreset.any,
            onDate,
          ),
          DsGap.h(ds.space.xs),
          chip(
            filters.payment == null
                ? tr.shChipPayment
                : salesPaymentLabel(context, filters.payment),
            filters.payment != null,
            onPayment,
          ),
          DsGap.h(ds.space.xs),
          chip(
            filters.status == null
                ? tr.shChipStatus
                : salesStatusLabel(context, filters.status),
            filters.status != null,
            onStatus,
          ),
          if (showUnsynced) ...[
            DsGap.h(ds.space.xs),
            DsChip.common(
              unsyncedCount > 0
                  ? '${tr.shChipUnsynced} · $unsyncedCount'
                  : tr.shChipUnsynced,
              selected: filters.onlyUnsynced,
              onTap: onUnsynced,
            ),
          ],
        ],
      ),
    );
  }
}

/// Pinned header holding the chips row, on the page background.
class SalesFilterHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final Color background;
  final double extent;

  const SalesFilterHeaderDelegate({
    required this.child,
    required this.background,
    required this.extent,
  });

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => ColoredBox(color: background, child: child);

  @override
  bool shouldRebuild(covariant SalesFilterHeaderDelegate old) =>
      old.child != child ||
      old.background != background ||
      old.extent != extent;
}
