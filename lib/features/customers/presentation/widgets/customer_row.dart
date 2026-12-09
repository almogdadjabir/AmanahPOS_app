import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/motion/motion_route.dart';
import 'package:amana_pos/features/customers/data/models/responses/customer_response_dto.dart';
import 'package:amana_pos/features/customers/presentation/bloc/customers_bloc.dart';
import 'package:amana_pos/features/customers/presentation/customer_detail_screen.dart';
import 'package:amana_pos/features/customers/presentation/customer_form_screen.dart';
import 'package:amana_pos/features/customers/presentation/widgets/customer_format.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

void openCustomerDetail(BuildContext context, CustomerData customer) {
  final bloc = context.read<CustomersBloc>();

  Navigator.of(context).push(
    motionPageRoute(
      BlocProvider.value(
        value: bloc,
        child: CustomerDetailScreen(customer: customer),
      ),
    ),
  );
}

/// Round initials avatar. Base size in rows, [isHero] on the detail hero.
class CustomerAvatar extends StatelessWidget {
  final CustomerData customer;
  final bool isHero;
  final bool inactive;

  const CustomerAvatar({
    super.key,
    required this.customer,
    this.isHero = false,
    this.inactive = false,
  });

  @override
  Widget build(BuildContext context) {
    final avatar = DsAvatar(
      customerInitials(customer),
      size: isHero ? DsAvatarSize.xxxl : DsAvatarSize.base,
    );

    return inactive ? Opacity(opacity: DsOpacity.o50, child: avatar) : avatar;
  }
}

/// Contacts-style list: a letter header, then a grouped card of rows.
class CustomerListGroups extends StatelessWidget {
  final List<CustomerData> customers;
  final bool canManage;

  /// Letter headers (Active list without a search). Search results and the
  /// Inactive list are one flat card.
  final bool grouped;

  const CustomerListGroups({
    super.key,
    required this.customers,
    required this.canManage,
    this.grouped = true,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final groups = grouped
        ? groupCustomers(customers)
        : [MapEntry('', customers)];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ds.space.sm,
      children: [
        for (final group in groups)
          DsList(
            header: grouped ? DsListHeader(title: group.key) : null,
            hasBackground: true,
            hasDivider: true,
            spacing: DsSpace.zero,
            children: [
              for (final customer in group.value)
                _SwipeRow(customer: customer, canManage: canManage),
            ],
          ),
      ],
    );
  }
}

class _SwipeRow extends StatelessWidget {
  final CustomerData customer;
  final bool canManage;

  const _SwipeRow({required this.customer, required this.canManage});

  @override
  Widget build(BuildContext context) {
    final active = customer.isActive != false;

    return DsSwipeActions(
      actions: [
        DsSwipeAction(
          label: context.tr.cuSwipeEdit,
          icon: PhosphorIconsRegular.pencilSimple,
          tone: DsSwipeTone.info,
          onPressed: () => openCustomerForm(context, customer: customer),
        ),
        if (canManage && active)
          DsSwipeAction(
            label: context.tr.cuSwipeDeactivate,
            icon: PhosphorIconsRegular.prohibit,
            tone: DsSwipeTone.negative,
            onPressed: () => confirmDeactivateCustomer(context, customer),
          ),
        if (canManage && !active)
          DsSwipeAction(
            label: context.tr.cuSwipeReactivate,
            icon: PhosphorIconsRegular.userCheck,
            tone: DsSwipeTone.positive,
            onPressed: () => reactivateCustomer(context, customer),
          ),
      ],
      child: CustomerRow(
        key: ValueKey(customer.id ?? customer.name),
        customer: customer,
      ),
    );
  }
}

class CustomerRow extends StatelessWidget {
  final CustomerData customer;

  const CustomerRow({super.key, required this.customer});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;

    final active = customer.isActive != false;
    final name = customer.name?.trim() ?? '';
    final phone = customer.phone?.trim() ?? '';
    final spent = double.tryParse(customer.totalPurchases ?? '') ?? 0;
    final isSynced = customer.syncMark == CustomerSyncMark.synced;
    final isFailed = customer.syncMark == CustomerSyncMark.failed;

    final badge = !active
        ? DsBadge.textBasic(tr.cuInactiveTag)
        : isSynced
        ? null
        : DsBadge.text(
            isFailed ? tr.shPillSyncFailed : tr.shPillNotSynced,
            type: isFailed ? DsBadgeType.negative : DsBadgeType.neutral,
          );

    return DsListItem(
      onTap: () => openCustomerDetail(context, customer),
      leading: CustomerAvatar(customer: customer, inactive: !active),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: ds.space.xs,
        children: [
          if (spent > 0)
            Directionality(
              textDirection: TextDirection.ltr,
              child: DsText.footnote(
                saleNumber(spent),
                color: ds.color.globalForegroundTertiary,
              ),
            ),
          DsIcon(
            PhosphorIconsRegular.caretRight,
            size: ds.space.md,
            mirrorInRtl: true,
            color: ds.color.globalForegroundDisabled,
          ),
        ],
      ),
      child: DsListText.twoLine(
        name,
        twoLineType: DsListTextTwoLineType.labelText,
        subtitle: phone.isEmpty ? null : ltrIsolate(phone),
        state: active
            ? DsListTextState.defaultState
            : DsListTextState.secondary,
        badge: badge,
      ),
    );
  }
}
