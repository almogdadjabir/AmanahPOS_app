import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/features/customers/data/models/responses/customer_response_dto.dart';
import 'package:amana_pos/features/customers/presentation/bloc/customers_bloc.dart';
import 'package:amana_pos/features/customers/presentation/customer_form_screen.dart';
import 'package:amana_pos/features/customers/presentation/widgets/customer_format.dart';
import 'package:amana_pos/features/customers/presentation/widgets/customer_row.dart';
import 'package:amana_pos/features/debts/presentation/customer_debt_section.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:url_launcher/url_launcher.dart';

class CustomerDetailScreen extends StatelessWidget {
  final CustomerData customer;

  const CustomerDetailScreen({super.key, required this.customer});

  Future<void> _launch(BuildContext context, Uri uri) async {
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (ok) return;
    } catch (_) {}
    if (context.mounted) {
      GlobalSnackBar.show(
        message: context.tr.somethingWentWrong,
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final canManage = !context.select<AuthBloc, bool>(
      (b) => b.state.permissions.isCashier,
    );

    // Live copy: an edit or status change shows up here without reopening.
    final c = context.select<CustomersBloc, CustomerData>((bloc) {
      for (final item in bloc.state.customers) {
        if (item.id == customer.id) return item;
      }
      return customer;
    });

    final active = c.isActive != false;
    final phone = c.phone?.trim() ?? '';
    final email = c.email?.trim() ?? '';
    final address = c.address?.trim() ?? '';
    final notes = c.notes?.trim() ?? '';
    final spent = double.tryParse(c.totalPurchases ?? '') ?? 0;
    final since = DateTime.tryParse(c.createdAt ?? '');
    final locale = Localizations.localeOf(context).toLanguageTag();

    return DsPage.pushed(
      title: tr.cuTitle,
      trailing: DsButton.ghost(
        label: tr.cuEdit,
        onPressed: () => openCustomerForm(context, customer: c),
      ),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          ds.space.md,
          MediaQuery.paddingOf(context).top + ds.space.xs,
          ds.space.md,
          MediaQuery.viewPaddingOf(context).bottom + ds.space.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: ds.space.sm,
          children: [
            Center(
              child: CustomerAvatar(
                customer: c,
                isHero: true,
                inactive: !active,
              ),
            ),
            DsText.title2(c.name?.trim() ?? '', align: TextAlign.center),
            if (phone.isNotEmpty)
              Directionality(
                textDirection: TextDirection.ltr,
                child: DsText.callout(
                  phone,
                  align: TextAlign.center,
                  color: ds.color.globalForegroundSecondary,
                ),
              ),
            if (!active) DsInlineAlert.warning(message: tr.cuInactiveBanner),
            Row(
              spacing: ds.space.xs,
              children: [
                Expanded(
                  child: DsTileButton.secondary(
                    expand: true,
                    icon: PhosphorIconsRegular.phone,
                    label: tr.cuCall,
                    onPressed: phone.isEmpty
                        ? null
                        : () =>
                              _launch(context, Uri(scheme: 'tel', path: phone)),
                  ),
                ),
                Expanded(
                  child: DsTileButton.secondary(
                    expand: true,
                    icon: PhosphorIconsRegular.whatsappLogo,
                    label: tr.cuWhatsApp,
                    onPressed: phoneDigits(phone).isEmpty
                        ? null
                        : () => _launch(
                            context,
                            Uri.parse('https://wa.me/${phoneDigits(phone)}'),
                          ),
                  ),
                ),
                Expanded(
                  child: DsTileButton.secondary(
                    expand: true,
                    icon: PhosphorIconsRegular.envelopeSimple,
                    label: tr.cuEmailAction,
                    onPressed: email.isEmpty
                        ? null
                        : () => _launch(
                            context,
                            Uri(scheme: 'mailto', path: email),
                          ),
                  ),
                ),
              ],
            ),
            Row(
              spacing: ds.space.xs,
              children: [
                Expanded(
                  child: _StatTile(
                    value: saleNumber(spent),
                    unit: tr.shUnit,
                    label: tr.cuTotalPurchases,
                  ),
                ),
                Expanded(
                  child: _StatTile(
                    value: '${c.loyaltyPoints ?? 0}',
                    label: tr.cuLoyalty,
                  ),
                ),
              ],
            ),
            CustomerDebtSection(
              customerId: c.id ?? customer.id ?? '',
              canWriteOff: canManage,
            ),
            if (phone.isNotEmpty || email.isNotEmpty || address.isNotEmpty)
              DsFormGroup(
                header: tr.cuContact,
                children: [
                  if (phone.isNotEmpty)
                    DsFormRow(
                      label: tr.cuPhone,
                      child: _Value(phone, isLtr: true),
                    ),
                  if (email.isNotEmpty)
                    DsFormRow(
                      label: tr.cuEmail,
                      child: _Value(email, isLtr: true),
                    ),
                  if (address.isNotEmpty)
                    _StackedRow(label: tr.cuAddress, value: address),
                ],
              ),
            if (notes.isNotEmpty)
              DsFormGroup(
                header: tr.cuNotes,
                children: [_StackedRow(value: notes, isStrong: true)],
              ),
            if (since != null)
              DsFormGroup(
                children: [
                  DsFormRow(
                    label: tr.cuSince,
                    child: _Value(
                      DateFormat.yMMM(locale).format(
                        getIt<BusinessClock>().toBusinessWallTime(since),
                      ),
                    ),
                  ),
                ],
              ),
            if (canManage)
              DsFormGroup(
                children: [
                  DsFormRow(
                    onTap: () => active
                        ? confirmDeactivateCustomer(context, c)
                        : reactivateCustomer(context, c),
                    child: Center(
                      child: DsText.body(
                        active ? tr.cuDeactivate : tr.cuReactivate,
                        color: active
                            ? ds.color.systemNegativeForegroundPrimary
                            : ds.brand.brandForegroundPrimary,
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String value;
  final String? unit;
  final String label;

  const _StatTile({required this.value, this.unit, required this.label});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: ds.space.sm,
        vertical: ds.space.sm,
      ),
      decoration: BoxDecoration(
        color: ds.color.globalBackgroundElevated,
        borderRadius: BorderRadius.circular(ds.radius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: ds.space.xs2,
        children: [
          DsAmount(
            value: value,
            unit: unit,
            size: DsAmountSize.title3,
            align: DsAmountAlign.start,
            singleLine: true,
          ),
          DsText.footnote(label, color: ds.color.globalForegroundTertiary),
        ],
      ),
    );
  }
}

class _Value extends StatelessWidget {
  final String text;
  final bool isLtr;

  const _Value(this.text, {this.isLtr = false});

  @override
  Widget build(BuildContext context) {
    final text = DsText.body(
      this.text,
      color: context.ds.color.globalForegroundSecondary,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      align: TextAlign.end,
    );

    return isLtr
        ? Directionality(textDirection: TextDirection.ltr, child: text)
        : text;
  }
}

/// Label above a wrapping value.
class _StackedRow extends StatelessWidget {
  final String? label;
  final String value;
  final bool isStrong;

  const _StackedRow({this.label, required this.value, this.isStrong = false});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return DsFormRow(
      crossAxisAlignment: CrossAxisAlignment.start,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: ds.space.xs2,
          children: [
            if (label != null) DsText.body(label!),
            DsText.callout(
              value,
              color: isStrong
                  ? ds.color.globalForegroundPrimary
                  : ds.color.globalForegroundSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
