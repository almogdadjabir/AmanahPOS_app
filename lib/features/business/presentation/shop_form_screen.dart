import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/business/data/models/responses/business_response_dto.dart';
import 'package:amana_pos/features/business/presentation/bloc/business_bloc.dart';
import 'package:amana_pos/features/business/presentation/widgets/settings/business_helpers.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// New / edit shop. [shop] null = new shop.
class ShopFormScreen extends StatefulWidget {
  final String businessId;
  final ShopData? shop;

  const ShopFormScreen({super.key, required this.businessId, this.shop});

  @override
  State<ShopFormScreen> createState() => _ShopFormScreenState();
}

class _ShopFormScreenState extends State<ShopFormScreen> {
  final _nameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  late bool _active;
  bool _saving = false;

  bool get _isEdit => widget.shop != null;

  @override
  void initState() {
    super.initState();
    final s = widget.shop;
    _nameCtrl.text = s?.name?.trim() ?? '';
    _addressCtrl.text = s?.address?.trim() ?? '';
    _phoneCtrl.text = s?.phone?.trim() ?? '';
    _active = s?.isActive != false;
    _nameCtrl.addListener(_refresh);
    _addressCtrl.addListener(_refresh);
    _phoneCtrl.addListener(_refresh);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  bool get _hasName => _nameCtrl.text.trim().length >= 2;

  bool get _changed {
    final s = widget.shop;
    if (s == null) return true;
    return _nameCtrl.text.trim() != (s.name?.trim() ?? '') ||
        _addressCtrl.text.trim() != (s.address?.trim() ?? '') ||
        _phoneCtrl.text.trim() != (s.phone?.trim() ?? '') ||
        _active != (s.isActive != false);
  }

  bool get _canSave => _hasName && _changed;

  Future<void> _save() async {
    if (_saving || !_canSave) return;
    final tr = context.tr;
    final bloc = context.read<BusinessBloc>();
    final name = _nameCtrl.text.trim();
    final address = _addressCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final result = nextBusinessSubmit(bloc);

    final shop = widget.shop;
    if (shop == null) {
      bloc.add(
        OnAddShop(
          businessId: widget.businessId,
          name: name,
          address: address.isEmpty ? null : address,
          phone: phone.isEmpty ? null : phone,
        ),
      );
    } else {
      final id = shop.id?.trim();
      if (id == null || id.isEmpty) {
        setState(() => _saving = false);
        GlobalSnackBar.show(message: tr.somethingWentWrong, isError: true);
        return;
      }
      bloc.add(
        OnEditShop(
          businessId: widget.businessId,
          shopId: id,
          name: name,
          address: address,
          phone: phone,
          isActive: _active,
        ),
      );
    }

    final state = await result;
    if (!mounted) return;

    if (state.submitStatus == BusinessSubmitStatus.success) {
      Navigator.of(context).pop();
      GlobalSnackBar.show(
        message: _isEdit ? tr.shSaved : tr.shAdded,
        isInfo: true,
      );
      return;
    }

    setState(() => _saving = false);
    GlobalSnackBar.show(
      message: state.submitError ?? tr.somethingWentWrong,
      isError: true,
      isAutoDismiss: false,
    );
  }

  Future<void> _toggleActive(bool value) async {
    if (value) {
      setState(() => _active = true);
      return;
    }
    final tr = context.tr;
    final name = _nameCtrl.text.trim().isNotEmpty
        ? _nameCtrl.text.trim()
        : tr.shop;
    final confirmed = await showDsConfirmSheet(
      context,
      title: tr.shDeactivateTitle(name),
      message: tr.shDeactivateBody,
      confirmLabel: tr.shDeactivateAction,
      cancelLabel: tr.cancel,
      isDestructive: true,
    );
    if (confirmed && mounted) setState(() => _active = false);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;

    return DsPage.pushed(
      title: _isEdit ? tr.shEdit : tr.shNew,
      trailing: DsButton.primary(
        label: tr.save,
        size: DsButtonSize.md,
        isLoading: _saving,
        onPressed: _canSave ? _save : null,
      ),
      child: SingleChildScrollView(
        clipBehavior: Clip.none,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          ds.space.md,
          MediaQuery.paddingOf(context).top + ds.space.md,
          ds.space.md,
          ds.space.xl3 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: ds.space.lg,
          children: [
            DsFormGroup(
              children: [
                DsFormRow(
                  label: '${tr.shName} *',
                  child: DsRowTextField(
                    controller: _nameCtrl,
                    hint: tr.shName,
                    textCapitalization: TextCapitalization.words,
                  ),
                ),
                DsFormRow(
                  label: tr.shAddress,
                  child: DsRowTextField(
                    controller: _addressCtrl,
                    hint: tr.optional,
                    textCapitalization: TextCapitalization.words,
                  ),
                ),
                DsFormRow(
                  label: tr.shPhone,
                  child: DsRowTextField(
                    controller: _phoneCtrl,
                    hint: tr.optional,
                    isNumeric: true,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
                    ],
                  ),
                ),
              ],
            ),
            if (_isEdit)
              DsFormGroup(
                footer: tr.shOpenFoot,
                children: [
                  DsSwitchRow(
                    title: tr.shOpenForSales,
                    value: _active,
                    onChanged: _toggleActive,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
