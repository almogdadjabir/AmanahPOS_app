import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/motion/motion_route.dart';
import 'package:amana_pos/features/users/presentation/bloc/users_bloc.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_actions.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_format.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_pickers.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

const _dial = '+249';
const _prefix = '$_dial ';

/// Opens the full-screen "New team member" form.
Future<void> openUserForm(BuildContext context) {
  final bloc = context.read<UserBloc>();
  return Navigator.of(context).push(
    motionPageRoute(
      BlocProvider.value(value: bloc, child: const _UserFormScreen()),
    ),
  );
}

/// Keeps "+249 " in front and only digits after it (max 10, a leading 0 is
/// allowed and dropped on save).
class _PhoneFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var text = newValue.text;
    if (!text.startsWith(_prefix)) {
      final digits = text.replaceAll(RegExp(r'\D'), '');
      final rest = digits.startsWith('249') ? digits.substring(3) : digits;
      text = _prefix + rest;
    }
    var digits = text.substring(_prefix.length).replaceAll(RegExp(r'\D'), '');
    if (digits.length > 10) digits = digits.substring(0, 10);
    final out = _prefix + digits;
    return TextEditingValue(
      text: out,
      selection: TextSelection.collapsed(offset: out.length),
    );
  }
}

class _UserFormScreen extends StatefulWidget {
  const _UserFormScreen();

  @override
  State<_UserFormScreen> createState() => _UserFormScreenState();
}

class _UserFormScreenState extends State<_UserFormScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController(text: _prefix);

  String _role = 'cashier';
  String? _shopId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl.addListener(_refresh);
    _phoneCtrl.addListener(_refresh);
    final shops = activeShops(context);
    if (shops.isNotEmpty) _shopId = shops.first.id;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  String get _digits {
    var d = _phoneCtrl.text.substring(_prefix.length);
    if (d.startsWith('0')) d = d.substring(1);
    return d;
  }

  bool get _canSave => _nameCtrl.text.trim().isNotEmpty && _digits.length == 9;

  Future<void> _save() async {
    if (_saving || !_canSave) return;
    FocusScope.of(context).unfocus();
    final tr = context.tr;
    setState(() => _saving = true);
    final ok = await runUserSubmit(
      context,
      OnAddUser(
        phone: '$_dial$_digits',
        fullName: _nameCtrl.text.trim(),
        role: _role,
        shopId: _shopId,
      ),
      successMessage: tr.tmSaved,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() => _saving = false);
    }
  }

  Future<void> _pickBranch() async {
    final shops = activeShops(context);
    if (shops.isEmpty) return;
    final picked = await showBranchPicker(
      context,
      shops: shops,
      current: _shopId,
    );
    if (picked != null && mounted) setState(() => _shopId = picked);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final multiShop = hasMultipleShops(context);
    final shops = activeShops(context);

    return DsPage.pushed(
      title: tr.tmNew,
      trailing: DsButton.primary(
        label: tr.save,
        size: DsButtonSize.md,
        isLoading: _saving,
        onPressed: _canSave && !_saving ? _save : null,
      ),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          ds.space.md,
          MediaQuery.paddingOf(context).top + ds.space.md,
          ds.space.md,
          ds.space.xl3 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: ds.space.xl,
          children: [
            DsFormGroup(
              footer: tr.tmSignFoot,
              children: [
                DsFormRow(
                  label: '${tr.tmFullName} *',
                  child: DsRowTextField(
                    controller: _nameCtrl,
                    hint: tr.tmFullName,
                    textCapitalization: TextCapitalization.words,
                  ),
                ),
                DsFormRow(
                  label: '${tr.tmPhone} *',
                  child: DsRowTextField(
                    controller: _phoneCtrl,
                    isNumeric: true,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [_PhoneFormatter()],
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: ds.space.xs,
              children: [
                DsListHeader(title: tr.tmRole),
                DsSegmentedControl(
                  segments: [
                    DsSegment(tr.tmRoleCashier),
                    DsSegment(tr.tmRoleManager),
                  ],
                  selectedIndex: _role == 'manager' ? 1 : 0,
                  onChanged: (i) =>
                      setState(() => _role = i == 1 ? 'manager' : 'cashier'),
                ),
                DsText.footnote(
                  userRoleDesc(context, _role),
                  color: ds.color.globalForegroundTertiary,
                ),
              ],
            ),
            if (multiShop)
              DsFormGroup(
                children: [
                  DsFormRow(
                    label: tr.tmBranch,
                    onTap: _pickBranch,
                    hasChevron: true,
                    child: DsRowValue(shopName(shops, _shopId) ?? '-'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
