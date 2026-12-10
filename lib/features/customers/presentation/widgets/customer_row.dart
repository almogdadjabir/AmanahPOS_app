import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/motion/motion_route.dart';
import 'package:amana_pos/features/customers/data/models/responses/customer_response_dto.dart';
import 'package:amana_pos/features/customers/presentation/bloc/customers_bloc.dart';
import 'package:amana_pos/features/customers/presentation/customer_detail_screen.dart';
import 'package:amana_pos/features/customers/presentation/customer_form_screen.dart';
import 'package:amana_pos/features/customers/presentation/widgets/customer_format.dart';
import 'package:amana_pos/features/customers/presentation/widgets/customer_style.dart';
import 'package:amana_pos/features/debts/presentation/customer_debt_section.dart';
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

/// Round initials avatar: soft brand fill, brand letters. [isHero] on the
/// detail page.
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
    final ds = context.ds;
    final side = ds.space(isHero ? 88 : 44);
    final avatar = Container(
      width: side,
      height: side,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: ds.brand.brandBackgroundSecondary,
        shape: BoxShape.circle,
      ),
      child: CustomerText(
        customerInitials(customer),
        size: isHero ? 30 : 15,
        weight: 600,
        color: ds.brand.brandForegroundPrimary,
        maxLines: 1,
      ),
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

  /// Customer id to what they owe, in cents.
  final Map<String, BigInt> owes;

  const CustomerListGroups({
    super.key,
    required this.customers,
    required this.canManage,
    this.grouped = true,
    this.owes = const {},
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final groups = grouped
        ? groupCustomers(customers)
        : [MapEntry('', customers)];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ds.space.xs2,
      children: [
        for (final group in groups) ...[
          if (grouped) CustomerSectionHeader(group.key),
          CustomerCard(
            children: [
              for (final customer in group.value)
                _SwipeRow(
                  customer: customer,
                  canManage: canManage,
                  owes: owes[customer.id],
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _SwipeRow extends StatelessWidget {
  final CustomerData customer;
  final bool canManage;

  final BigInt? owes;

  const _SwipeRow({required this.customer, required this.canManage, this.owes});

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
        owes: owes,
      ),
    );
  }
}

class CustomerRow extends StatelessWidget {
  final CustomerData customer;

  final BigInt? owes;

  const CustomerRow({super.key, required this.customer, this.owes});

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;

    final active = customer.isActive != false;
    final name = customer.name?.trim() ?? '';
    final phone = customer.phone?.trim() ?? '';
    final isSynced = customer.syncMark == CustomerSyncMark.synced;
    final isFailed = customer.syncMark == CustomerSyncMark.failed;

    final pill = !active
        ? CustomerPill(tr.cuInactiveTag)
        : isSynced
        ? null
        : CustomerPill(
            isFailed ? tr.shPillSyncFailed : tr.shPillNotSynced,
            negative: isFailed,
          );

    return CustomerRowTile(
      onTap: () => openCustomerDetail(context, customer),
      leading: CustomerAvatar(customer: customer, inactive: !active),
      title: name,
      subtitle: phone.isEmpty ? null : ltrIsolate(groupPhone(phone)),
      pill: pill,
      muted: !active,
      trailing: CustomerOwesTrailing(owes: owes),
    );
  }
}

/// "12,500 / owes" in red when money is owed, then the chevron.
class CustomerOwesTrailing extends StatelessWidget {
  final BigInt? owes;

  const CustomerOwesTrailing({super.key, this.owes});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final amount = owes;

    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: ds.space(12),
      children: [
        if (amount != null && amount > BigInt.zero)
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Directionality(
                textDirection: TextDirection.ltr,
                child: CustomerText(
                  debtNumber(amount),
                  size: 16,
                  color: ds.color.systemNegativeBackgroundPrimary,
                ),
              ),
              CustomerText(
                context.tr.cuOwesTag,
                size: 12,
                color: ds.color.globalForegroundSecondary,
              ),
            ],
          ),
        const CustomerCaret(),
      ],
    );
  }
}
