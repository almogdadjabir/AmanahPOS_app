import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/features/business_features.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/features/customers/data/customer_profile_reader.dart';
import 'package:amana_pos/features/customers/data/models/responses/customer_response_dto.dart';
import 'package:amana_pos/features/customers/presentation/customer_form_screen.dart';
import 'package:amana_pos/features/customers/presentation/widgets/customer_format.dart';
import 'package:amana_pos/features/customers/presentation/widgets/customer_purchases.dart';
import 'package:amana_pos/features/customers/presentation/widgets/customer_row.dart';
import 'package:amana_pos/features/customers/presentation/widgets/customer_style.dart';
import 'package:amana_pos/features/debts/data/debt_reader.dart';
import 'package:amana_pos/features/debts/domain/debt.dart';
import 'package:amana_pos/features/debts/presentation/customer_debt_section.dart';
import 'package:amana_pos/features/main_screen/data/app_feature.dart';
import 'package:amana_pos/features/main_screen/presentation/bloc/navigation_bloc.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:url_launcher/url_launcher.dart';

class CustomerDetailScreen extends StatefulWidget {
  final CustomerData customer;
  final CustomerProfileReader? reader;
  final DebtReader? debts;

  const CustomerDetailScreen({
    super.key,
    required this.customer,
    this.reader,
    this.debts,
  });

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  late final CustomerProfileReader _reader =
      widget.reader ?? getIt<CustomerProfileReader>();
  late final DebtReader _debts = widget.debts ?? getIt<DebtReader>();
  late final String _id = widget.customer.id ?? '';

  // Created once: streams built in build() re-ran their queries every time.
  late final Stream<CustomerData?> _customer = _reader.watchCustomer(_id);
  late final Stream<CustomerPurchases> _purchases = _reader.watchPurchases(_id);
  late final Stream<BigInt> _balance = _debts.watchBalance(_id);
  late final Stream<List<DebtLedgerEntry>> _ledger = _debts.watchLedger(_id);
  late final Stream<List<Debtor>> _debtors = _debts.watchDebtors();

  final _subs = <StreamSubscription<void>>[];
  StreamSubscription<BusinessFeatures>? _featuresSub;

  /// The whole row from this phone. Until it is read, nothing may be edited:
  /// the screen can be opened with only a name.
  CustomerData? _full;
  CustomerPurchases? _bought;
  BigInt _owes = BigInt.zero;
  List<DebtLedgerEntry> _entries = const [];
  DateTime? _since;
  bool _onAccount = true;

  @override
  void initState() {
    super.initState();
    void listen<T>(Stream<T> stream, void Function(T) apply) {
      _subs.add(
        stream.listen((value) {
          if (mounted) setState(() => apply(value));
        }, onError: (_) {}),
      );
    }

    listen(_customer, (v) => _full = v);
    listen(_purchases, (v) => _bought = v);
    listen(_balance, (v) => _owes = v);
    listen(_ledger, (v) => _entries = v);
    listen(_debtors, (v) {
      _since = null;
      for (final d in v) {
        if (d.customerId == _id) _since = d.since;
      }
    });
    if (getIt.isRegistered<BusinessFeaturesService>()) {
      final features = getIt<BusinessFeaturesService>();
      _onAccount = features.current.onAccount;
      _featuresSub = features.changes.listen((f) {
        if (mounted) setState(() => _onAccount = f.onAccount);
      });
    }
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _featuresSub?.cancel();
    super.dispose();
  }

  Future<void> _launch(Uri uri) async {
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (ok) return;
    } catch (_) {}
    if (mounted) {
      GlobalSnackBar.show(
        message: context.tr.somethingWentWrong,
        isError: true,
      );
    }
  }

  void _remind(CustomerData c) {
    final auth = context.read<AuthBloc>().state;
    final shop =
        auth.defaultBusiness?.name ?? auth.profile?.fullName ?? 'AmanaPOS';
    final message = context.tr.cuReminderText(
      _firstName(c),
      shop,
      saleMoney(context, _owes.toDouble() / 100),
    );
    _launch(
      Uri.parse(
        'https://wa.me/${whatsappNumber(c.phone ?? '')}'
        '?text=${Uri.encodeComponent(message)}',
      ),
    );
  }

  /// Puts the customer on the ticket and goes to Sell.
  void _newSale(CustomerData c) {
    final pos = context.read<PosBloc>();
    // A ticket on someone else's account must not move to this customer:
    // clearing first drops On account, so the cashier picks it again.
    final previous = pos.state.customerId;
    if (previous != null && previous != _id) {
      pos.add(const PosCustomerCleared());
    }
    pos.add(PosCustomerSelected(id: _id, name: c.name?.trim() ?? ''));
    context.read<NavigationBloc>().add(
      const NavigationFeatureSelected(AppFeature.pos),
    );
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  static String _firstName(CustomerData c) =>
      (c.name ?? '').trim().split(RegExp(r'\s+')).first;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final canManage = !context.select<AuthBloc, bool>(
      (b) => b.state.permissions.isCashier,
    );

    final c = _full ?? widget.customer;
    final loaded = _full != null;
    final active = c.isActive != false;
    final phone = c.phone?.trim() ?? '';
    final email = c.email?.trim() ?? '';
    final address = c.address?.trim() ?? '';
    final notes = c.notes?.trim() ?? '';
    final since = DateTime.tryParse(c.createdAt ?? '');
    final locale = Localizations.localeOf(context).toLanguageTag();
    final bought = _bought;
    final owes = _onAccount && _owes > BigInt.zero;
    final wa = whatsappNumber(phone);

    return DsPage.pushed(
      title: tr.cuTitle,
      trailing: loaded
          ? DsButton.ghost(
              label: tr.cuEdit,
              onPressed: () => openCustomerForm(context, customer: c),
            )
          : null,
      dock: loaded && active
          ? DsDock(
              child: CustomerButton(
                large: true,
                icon: PhosphorIconsBold.plus,
                label: tr.cuNewSale(_firstName(c)),
                onPressed: () => _newSale(c),
              ),
            )
          : null,
      child: Builder(
        builder: (context) => SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            ds.space.md,
            DsPage.contentTop(context) + ds.space.xs,
            ds.space.md,
            MediaQuery.paddingOf(context).bottom + ds.space.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: ds.space.sm,
            children: [
              Padding(
                padding: EdgeInsets.only(top: ds.space(6)),
                child: Column(
                  children: [
                    CustomerAvatar(
                      customer: c,
                      isHero: true,
                      inactive: !active,
                    ),
                    SizedBox(height: ds.space(10)),
                    CustomerText(
                      c.name?.trim() ?? '',
                      size: 24,
                      weight: 600,
                      align: TextAlign.center,
                    ),
                    if (phone.isNotEmpty)
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: CustomerText(
                          groupPhone(phone),
                          size: 16,
                          align: TextAlign.center,
                          color: ds.color.globalForegroundSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              if (!active) DsInlineAlert.warning(message: tr.cuInactiveBanner),
              Row(
                spacing: ds.space.xs,
                children: [
                  Expanded(
                    child: CustomerActionTile(
                      icon: PhosphorIconsRegular.phone,
                      label: tr.cuCall,
                      onPressed: phone.isEmpty
                          ? null
                          : () => _launch(Uri(scheme: 'tel', path: phone)),
                    ),
                  ),
                  Expanded(
                    child: CustomerActionTile(
                      icon: PhosphorIconsRegular.whatsappLogo,
                      label: tr.cuWhatsApp,
                      onPressed: wa.isEmpty
                          ? null
                          : () => _launch(Uri.parse('https://wa.me/$wa')),
                    ),
                  ),
                ],
              ),
              if (c.syncMark == CustomerSyncMark.failed)
                CustomerAlert(
                  message: tr.cuSaveFailed,
                  actionLabel: tr.cuTryAgain,
                  onAction: () => _reader.retrySync(_id),
                ),
              if (owes)
                CustomerDebtCard(
                  customerId: _id,
                  balance: _owes,
                  since: _since,
                  canWriteOff: canManage,
                  onRemind: wa.isEmpty ? null : () => _remind(c),
                ),
              if (bought != null && bought.sales.isNotEmpty) ...[
                Row(
                  spacing: ds.space.xs,
                  children: [
                    Expanded(
                      child: _StatTile(
                        value: saleNumber(bought.bought),
                        unit: tr.shUnit,
                        label: tr.cuBought,
                      ),
                    ),
                    Expanded(
                      child: _StatTile(
                        value: customerDay(context, bought.lastVisit!),
                        label: tr.cuLastVisit,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CustomerSectionHeader(
                      tr.cuPurchases,
                      actionLabel: bought.sales.length > 3 ? tr.cuSeeAll : null,
                      onAction: () => openCustomerPurchases(
                        context,
                        reader: _reader,
                        customerId: _id,
                      ),
                    ),
                    CustomerPurchaseList(
                      reader: _reader,
                      sales: bought.sales.take(3).toList(),
                    ),
                  ],
                ),
              ],
              if (bought != null && bought.sales.isEmpty)
                DecoratedBox(
                  decoration: customerCardDecoration(context),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: ds.space(20),
                      vertical: ds.space(28),
                    ),
                    child: Column(
                      children: [
                        DsIcon(
                          PhosphorIconsRegular.shoppingCartSimple,
                          size: ds.space(40),
                          color: ds.brand.brandForegroundPrimary,
                        ),
                        SizedBox(height: ds.space(8)),
                        CustomerText(
                          tr.cuNoPurchases,
                          size: 16,
                          weight: 700,
                          align: TextAlign.center,
                        ),
                        SizedBox(height: ds.space(4)),
                        CustomerText(
                          tr.cuNoPurchasesBody(_firstName(c)),
                          size: 16,
                          align: TextAlign.center,
                          color: ds.color.globalForegroundSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              if (_onAccount) CustomerPaymentsList(ledger: _entries),
              if (loaded &&
                  (email.isNotEmpty ||
                      address.isNotEmpty ||
                      notes.isNotEmpty ||
                      since != null))
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CustomerSectionHeader(tr.cuDetails),
                    CustomerCard(
                      children: [
                        if (email.isNotEmpty)
                          CustomerRowTile(
                            onTap: () =>
                                _launch(Uri(scheme: 'mailto', path: email)),
                            title: tr.cuEmail,
                            subtitle: ltrIsolate(email),
                          ),
                        if (address.isNotEmpty)
                          CustomerRowTile(
                            title: tr.cuAddress,
                            subtitle: address,
                          ),
                        if (notes.isNotEmpty)
                          CustomerRowTile(title: tr.cuNotes, subtitle: notes),
                        if (since != null)
                          CustomerRowTile(
                            title: tr.cuSince,
                            trailing: CustomerText(
                              DateFormat.yMMM(locale).format(
                                getIt<BusinessClock>().toBusinessWallTime(
                                  since,
                                ),
                              ),
                              size: 16,
                              color: ds.color.globalForegroundSecondary,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              if (canManage && loaded)
                CustomerCard(
                  children: [
                    DsPressable(
                      onPressed: () => active
                          ? confirmDeactivateCustomer(context, c)
                          : reactivateCustomer(context, c),
                      child: Padding(
                        padding: EdgeInsets.all(ds.space(14)),
                        child: CustomerText(
                          active ? tr.cuDeactivate : tr.cuReactivate,
                          size: 16,
                          align: TextAlign.center,
                          color: active
                              ? ds.color.systemNegativeBackgroundPrimary
                              : ds.brand.brandForegroundPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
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
    final suffix = unit;

    return Container(
      padding: EdgeInsets.all(ds.space(12)),
      decoration: customerCardDecoration(context, radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (suffix != null)
            CustomerAmount(
              value: value,
              unit: suffix,
              size: 20,
              unitSize: 12,
              weight: 600,
              unitColor: ds.color.globalForegroundSecondary,
            )
          else
            CustomerText(value, size: 20, weight: 600, maxLines: 1),
          CustomerText(
            label,
            size: 13,
            color: ds.color.globalForegroundSecondary,
          ),
        ],
      ),
    );
  }
}
