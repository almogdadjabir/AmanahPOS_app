import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart' hide BusinessStatus;
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/shop_scope.dart';
import 'package:amana_pos/common/services/image/app_image_picker.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/features/business/data/models/responses/business_response_dto.dart';
import 'package:amana_pos/features/business/presentation/bloc/business_bloc.dart';
import 'package:amana_pos/core/fx/fx_currency_words.dart';
import 'package:amana_pos/features/fx_pricing/presentation/settings/fx_settings_format.dart';
import 'package:amana_pos/features/business/presentation/widgets/settings/business_helpers.dart';
import 'package:amana_pos/features/business/presentation/widgets/settings/business_logo_field.dart';
import 'package:amana_pos/features/settings/domain/loose_sales_setting.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Business profile and tax settings (owner). One form, Save in the bar.
class BusinessSettingsScreen extends StatefulWidget {
  const BusinessSettingsScreen({super.key});

  @override
  State<BusinessSettingsScreen> createState() => _BusinessSettingsScreenState();
}

class _Snapshot {
  final String name;
  final String phone;
  final String email;
  final String address;
  final bool taxOn;
  final String taxName;
  final String taxRate;
  final bool inclusive;

  const _Snapshot({
    required this.name,
    required this.phone,
    required this.email,
    required this.address,
    required this.taxOn,
    required this.taxName,
    required this.taxRate,
    required this.inclusive,
  });
}

String _rateText(String? raw) {
  final v = double.tryParse(raw ?? '');
  if (v == null) return '';
  return v % 1 == 0 ? v.toStringAsFixed(0) : v.toString();
}

class _BusinessSettingsScreenState extends State<BusinessSettingsScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _taxNameCtrl = TextEditingController();
  final _taxRateCtrl = TextEditingController();

  bool _taxOn = false;
  bool _inclusive = false;
  bool _saving = false;
  String? _loadedId;
  _Snapshot? _base;
  PickedAppImage? _pickedLogo;
  bool _fxAvailable = false;

  @override
  void initState() {
    super.initState();
    FxFormat.available().then((v) {
      if (mounted && v) setState(() => _fxAvailable = true);
    });
    // Re-read the saved list: a logo changed elsewhere arrives with the sync.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<BusinessBloc>().add(const OnBusinessInitial());
    });
    for (final c in [
      _nameCtrl,
      _phoneCtrl,
      _emailCtrl,
      _addressCtrl,
      _taxNameCtrl,
      _taxRateCtrl,
    ]) {
      c.addListener(_refresh);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _taxNameCtrl.dispose();
    _taxRateCtrl.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  /// Fills the form once from the loaded business.
  void _load(BusinessData b) {
    if (_loadedId == b.id) return;
    _loadedId = b.id;
    _nameCtrl.text = b.name?.trim() ?? '';
    _phoneCtrl.text = b.phone?.trim() ?? '';
    _emailCtrl.text = b.email?.trim() ?? '';
    _addressCtrl.text = b.address?.trim() ?? '';
    _taxOn = b.taxEnabled == true;
    _inclusive = b.taxInclusive == true;
    _taxNameCtrl.text = b.taxName?.trim() ?? '';
    _taxRateCtrl.text = _rateText(b.taxRate);
    _base = _current();
  }

  _Snapshot _current() => _Snapshot(
    name: _nameCtrl.text.trim(),
    phone: _phoneCtrl.text.trim(),
    email: _emailCtrl.text.trim(),
    address: _addressCtrl.text.trim(),
    taxOn: _taxOn,
    taxName: _taxNameCtrl.text.trim(),
    taxRate: _taxRateCtrl.text.trim(),
    inclusive: _inclusive,
  );

  bool get _changed {
    final b = _base;
    if (b == null) return false;
    final c = _current();
    if (c.name != b.name ||
        c.phone != b.phone ||
        c.email != b.email ||
        c.address != b.address ||
        c.taxOn != b.taxOn) {
      return true;
    }
    // Tax detail only matters while tax is on.
    return c.taxOn &&
        (c.taxName != b.taxName ||
            c.taxRate != b.taxRate ||
            c.inclusive != b.inclusive);
  }

  double? get _rate => double.tryParse(_taxRateCtrl.text.trim());

  bool get _canSave =>
      _nameCtrl.text.trim().isNotEmpty && (_changed || _pickedLogo != null);

  Future<void> _save(String businessId) async {
    if (_saving || !_canSave) return;
    final tr = context.tr;

    final rate = _rate;
    if (_taxOn && (rate == null || rate < 0 || rate > 100)) {
      GlobalSnackBar.show(message: tr.bsTaxRateInvalid, isError: true);
      return;
    }

    final bloc = context.read<BusinessBloc>();
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final result = nextBusinessSubmit(bloc);
    bloc.add(
      OnEditBusiness(
        businessId: businessId,
        name: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        address: _addressCtrl.text.trim(),
        taxEnabled: _taxOn,
        taxName: _taxOn ? _taxNameCtrl.text.trim() : null,
        taxRate: _taxOn ? rate : null,
        taxInclusive: _taxOn ? _inclusive : null,
        logo: _pickedLogo,
      ),
    );
    final state = await result;
    if (!mounted) return;

    if (state.submitStatus == BusinessSubmitStatus.success) {
      setState(() {
        _saving = false;
        _pickedLogo = null;
        _base = _current();
      });
      GlobalSnackBar.show(message: tr.bsSaved, isInfo: true);
      return;
    }

    setState(() => _saving = false);
    GlobalSnackBar.show(
      message: state.submitError ?? tr.somethingWentWrong,
      isError: true,
      isAutoDismiss: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final fallback = context.select<AuthBloc, BusinessData?>(
      (b) => b.state.defaultBusiness,
    );
    final business = context.select<BusinessBloc, BusinessData?>(
      (b) => currentBusiness(b.state, fallback),
    );
    if (business != null) _load(business);
    final id = business?.id;

    return DsPage.pushed(
      title: tr.bsTitle,
      trailing: DsButton.primary(
        label: tr.save,
        size: DsButtonSize.md,
        isLoading: _saving,
        onPressed: id != null && _canSave ? () => _save(id) : null,
      ),
      child: business == null
          ? Center(child: DsSpinner(color: ds.brand.brandBackgroundPrimary))
          : _form(context, business),
    );
  }

  Widget _form(BuildContext context, BusinessData business) {
    final ds = context.ds;
    final tr = context.tr;
    final shopCount = business.shopCount ?? business.shops?.length ?? 0;
    final multiShop = businessHasMultipleShops(business);

    return SingleChildScrollView(
      clipBehavior: Clip.none,
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        ds.space.md,
        DsPage.contentTop(context),
        ds.space.md,
        ds.space.xl3 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ds.space.lg,
        children: [
          BusinessLogoField(
            name: business.name?.trim() ?? '',
            logoUrl: business.logo,
            picked: _pickedLogo,
            onChanged: (image) => setState(() => _pickedLogo = image),
          ),
          DsFormGroup(
            children: [
              DsFormRow(
                label: '${tr.bsName} *',
                child: DsRowTextField(
                  controller: _nameCtrl,
                  hint: tr.bsName,
                  textCapitalization: TextCapitalization.words,
                ),
              ),
              DsFormRow(
                label: tr.bsPhone,
                child: DsRowTextField(
                  controller: _phoneCtrl,
                  hint: tr.optional,
                  isNumeric: true,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
                  ],
                ),
              ),
              DsFormRow(
                label: tr.bsEmail,
                child: DsRowTextField(
                  controller: _emailCtrl,
                  hint: tr.optional,
                  isNumeric: true,
                  keyboardType: TextInputType.emailAddress,
                  textCapitalization: TextCapitalization.none,
                ),
              ),
              DsFormRow(
                label: tr.bsAddress,
                child: DsRowTextField(
                  controller: _addressCtrl,
                  hint: tr.optional,
                  textInputAction: TextInputAction.done,
                  textCapitalization: TextCapitalization.words,
                ),
              ),
            ],
          ),
          DsFormGroup(
            header: multiShop ? tr.bsShops : null,
            children: [
              DsFormRow(
                label: multiShop ? tr.bsShops : tr.bsAddBranch,
                hasChevron: true,
                onTap: () => Navigator.of(
                  context,
                ).pushNamed(RouteStrings.shopManagementScreen),
                child: multiShop
                    ? DsRowValue(tr.bsShopsCount(shopCount))
                    : const SizedBox.shrink(),
              ),
            ],
          ),
          DsFormGroup(
            header: tr.bsTax,
            footer: _taxOn
                ? tr.bsTaxFootOn
                : (multiShop ? tr.bsTaxFootOff : tr.bsTaxFootOffSingle),
            children: [
              DsSwitchRow(
                title: tr.bsChargeTax,
                value: _taxOn,
                onChanged: (v) => setState(() => _taxOn = v),
              ),
              if (_taxOn) ...[
                DsFormRow(
                  label: tr.bsTaxName,
                  child: DsRowTextField(
                    controller: _taxNameCtrl,
                    hint: 'VAT',
                    textCapitalization: TextCapitalization.characters,
                  ),
                ),
                DsFormRow(
                  label: tr.bsTaxRate,
                  child: DsRowTextField(
                    controller: _taxRateCtrl,
                    hint: '0',
                    isNumeric: true,
                    suffix: '%',
                    textInputAction: TextInputAction.done,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                  ),
                ),
                DsSwitchRow(
                  title: tr.bsTaxInclusive,
                  value: _inclusive,
                  onChanged: (v) => setState(() => _inclusive = v),
                ),
              ],
            ],
          ),
          // Dukan: applies at once (a switch for this device, not part of Save).
          ValueListenableBuilder<bool>(
            valueListenable: LooseSalesSetting.enabled,
            builder: (_, on, _) => DsFormGroup(
              header: tr.lsGroup,
              footer: tr.lsSettingHint,
              children: [
                DsSwitchRow(
                  title: tr.lsSettingTitle,
                  value: on,
                  onChanged: LooseSalesSetting.set,
                ),
              ],
            ),
          ),
          if (_fxAvailable)
            DsFormGroup(
              children: [
                DsFormRow(
                  label: tr.fxSettingsTitle(
                    FxCurrencyWords.of(
                      code: 'USD',
                      arabic:
                          Localizations.localeOf(context).languageCode == 'ar',
                    ).plural,
                  ),
                  hasChevron: true,
                  onTap: () => Navigator.of(
                    context,
                  ).pushNamed(RouteStrings.fxSettingsScreen),
                  child: const SizedBox.shrink(),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
