import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/features/business_features.dart';
import 'package:amana_pos/features/customers/domain/customer_service.dart';
import 'package:amana_pos/features/shifts/presentation/shift_format.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../data/debt_reader.dart';

/// Picks the customer for the ticket. Returns null when cancelled. A customer
/// can also be created here; it is saved offline like any customer.
Future<PickCustomer?> showCustomerPicker(
  BuildContext context, {
  DebtReader? reader,
  CustomerService Function()? customers,
}) => showDsSheet<PickCustomer>(
  context,
  builder: (_) => CustomerPickerSheet(
    reader: reader ?? getIt<DebtReader>(),
    customers: customers ?? () => getIt<CustomerService>(),
  ),
);

class CustomerPickerSheet extends StatefulWidget {
  const CustomerPickerSheet({
    super.key,
    required this.reader,
    required this.customers,
  });

  final DebtReader reader;
  final CustomerService Function() customers;

  @override
  State<CustomerPickerSheet> createState() => _CustomerPickerSheetState();
}

class _CustomerPickerSheetState extends State<CustomerPickerSheet> {
  final _query = TextEditingController();
  List<PickCustomer> _rows = const [];
  bool _loaded = false;
  bool _creating = false;
  final _name = TextEditingController();
  final _phone = TextEditingController();
  bool _saving = false;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _query.dispose();
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final gen = ++_gen;
    final List<PickCustomer> r;
    try {
      r = await widget.reader.customers(_query.text);
    } catch (_) {
      if (!mounted || gen != _gen) return;
      // Leave the skeleton: say so and keep whatever was listed.
      setState(() => _loaded = true);
      GlobalSnackBar.showError(message: context.tr.somethingWentWrong);
      return;
    }
    if (!mounted || gen != _gen) return;
    setState(() {
      _rows = r;
      _loaded = true;
    });
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    if (name.isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      final id = await widget.customers().create(
        name: name,
        phone: _phone.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(
        PickCustomer(
          id: id,
          name: name,
          phone: _phone.text.trim(),
          owes: BigInt.zero,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      GlobalSnackBar.showError(message: context.tr.somethingWentWrong);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    // Amounts owed are part of On account.
    final showOwes =
        !getIt.isRegistered<BusinessFeaturesService>() ||
        getIt<BusinessFeaturesService>().current.onAccount;

    if (_creating) {
      return DsOverlay(
        title: tr.dtNewCustomer,
        leading: DsButton.ghost(
          label: tr.cancel,
          onPressed: () => setState(() => _creating = false),
        ),
        actions: [
          DsButton.primary(
            label: tr.dtNewCustomer,
            isLoading: _saving,
            onPressed: _name.text.trim().isEmpty ? null : _create,
          ),
        ],
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: ds.space.md),
          child: DsFormGroup(
            children: [
              DsFormRow(
                label: tr.cuName,
                child: DsRowTextField(
                  controller: _name,
                  hint: tr.cuName,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              DsFormRow(
                label: tr.cuPhone,
                child: DsRowTextField(
                  controller: _phone,
                  hint: tr.cuPhone,
                  keyboardType: TextInputType.phone,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return DsOverlay(
      title: tr.dtCustomer,
      leading: DsButton.ghost(
        label: tr.cancel,
        onPressed: () => Navigator.of(context).pop(),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: ds.space.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: ds.space.sm,
          children: [
            DsSearchField(
              controller: _query,
              placeholder: tr.dtSearch,
              onChanged: (_) => unawaited(_load()),
            ),
            DsButton.secondary(
              icon: PhosphorIconsRegular.plus,
              label: tr.dtNewCustomer,
              isElevated: false,
              onPressed: () => setState(() => _creating = true),
            ),
            if (_loaded && _rows.isEmpty)
              Padding(
                padding: EdgeInsetsDirectional.all(ds.space.xl),
                child: DsText.body(
                  tr.dtNoCustomers,
                  align: TextAlign.center,
                  color: ds.color.globalForegroundSecondary,
                ),
              ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 360),
              child: SingleChildScrollView(
                child: DsList(
                  hasDivider: true,
                  children: [
                    for (final c in _rows)
                      DsListItem(
                        onTap: () => Navigator.of(context).pop(c),
                        trailing: showOwes && c.owes > BigInt.zero
                            ? Directionality(
                                textDirection: TextDirection.ltr,
                                child: DsText.callout(
                                  shiftMoney(c.owes),
                                  color:
                                      ds.color.systemNegativeForegroundPrimary,
                                ),
                              )
                            : null,
                        child: c.phone.isNotEmpty
                            ? DsListText.twoLine(
                                c.name,
                                twoLineType: DsListTextTwoLineType.labelText,
                                subtitle: c.phone,
                              )
                            : DsListText.oneLine(c.name),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
