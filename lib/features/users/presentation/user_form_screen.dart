import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/motion/motion_route.dart';
import 'package:amana_pos/common/widgets/page_kit.dart';
import 'package:amana_pos/features/customers/presentation/widgets/customer_format.dart'
    show ltrIsolate;
import 'package:amana_pos/features/users/data/models/responses/user_response_dto.dart';
import 'package:amana_pos/features/users/presentation/bloc/users_bloc.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_actions.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_format.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_pickers.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_row.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_sign_in_steps.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

const _dial = '+249';
const _prefix = '$_dial ';

/// Opens the name editor of a team member.
Future<void> openUserNameForm(BuildContext context, UserData user) {
  final bloc = context.read<UserBloc>();
  return Navigator.of(context).push(
    motionPageRoute(
      BlocProvider.value(
        value: bloc,
        child: _UserNameScreen(user: user),
      ),
    ),
  );
}

/// Opens the full-screen "New team member" form.
Future<void> openUserForm(BuildContext context) {
  final bloc = context.read<UserBloc>();
  return Navigator.of(context).push(
    motionPageRoute(
      BlocProvider.value(value: bloc, child: const _UserFormScreen()),
    ),
  );
}

/// Keeps "+249 " in front and only digits after it, grouped 2-3-4. A leading
/// 0 is dropped as typed.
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
    var digits = text
        .substring(_prefix.length)
        .replaceAll(RegExp(r'\D'), '')
        .replaceFirst(RegExp(r'^0+'), '');
    if (digits.length > 9) digits = digits.substring(0, 9);
    final out = StringBuffer(_prefix);
    for (var i = 0; i < digits.length; i++) {
      if (i == 2 || i == 5) out.write(' ');
      out.write(digits[i]);
    }
    final value = out.toString();
    return TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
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
  String? _firstShopId;
  bool _saving = false;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl.addListener(_refresh);
    _phoneCtrl.addListener(_refresh);
    final shops = activeShops(context);
    if (shops.isNotEmpty) _shopId = _firstShopId = shops.first.id;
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

  String get _digits =>
      _phoneCtrl.text.substring(_prefix.length).replaceAll(' ', '');

  /// Someone in the team who already signs in with the typed number.
  UserData? _duplicate(List<UserData> team) {
    if (_digits.length != 9) return null;
    for (final u in team) {
      if (u.phone?.replaceAll(' ', '') == '$_dial$_digits') return u;
    }
    return null;
  }

  bool get _isDirty =>
      !_saved &&
      (_nameCtrl.text.trim().isNotEmpty ||
          _digits.isNotEmpty ||
          _role != 'cashier' ||
          _shopId != _firstShopId);

  Future<void> _confirmDiscard() async {
    final tr = context.tr;
    final navigator = Navigator.of(context);
    final discard = await showDsConfirmSheet(
      context,
      title: tr.cuDiscardTitle,
      message: tr.cuDiscardBody,
      confirmLabel: tr.cuDiscard,
      cancelLabel: tr.cuKeepEditing,
      isDestructive: true,
    );
    if (discard && mounted) navigator.pop();
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    final tr = context.tr;
    final navigator = Navigator.of(context);
    final name = _nameCtrl.text.trim();
    final phone = '$_dial$_digits';
    setState(() => _saving = true);
    final ok = await runUserSubmit(
      context,
      OnAddUser(phone: phone, fullName: name, role: _role, shopId: _shopId),
      successMessage: tr.tmSaved,
    );
    if (!mounted) return;
    if (!ok) {
      setState(() => _saving = false);
      return;
    }
    setState(() => _saved = true);
    await showAddedSheet(context, name: name, phone: phone);
    if (mounted) navigator.pop();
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
    final team = context.select<UserBloc, List<UserData>>(
      (b) => b.state.userList,
    );
    // After saving, the new member is in the list: not a duplicate of itself.
    final duplicate = _saving || _saved ? null : _duplicate(team);
    final canSave =
        _nameCtrl.text.trim().isNotEmpty &&
        _digits.length == 9 &&
        duplicate == null;

    final page = DsPage.pushed(
      title: tr.tmNew,
      trailing: DsButton.primary(
        label: tr.save,
        size: DsButtonSize.md,
        isLoading: _saving && !_saved,
        onPressed: canSave && !_saving ? _save : null,
      ),
      child: Builder(
        builder: (context) => SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            ds.space.md,
            DsPage.contentTop(context) + ds.space.xs,
            ds.space.md,
            ds.space.xl3 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: ds.space(10),
            children: [
              KitCard(
                children: [
                  KitFormRow(
                    label: tr.pfName,
                    child: DsRowTextField(
                      controller: _nameCtrl,
                      hint: tr.tmFullName,
                      textCapitalization: TextCapitalization.words,
                    ),
                  ),
                  KitFormRow(
                    label: tr.tmPhone,
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: DsRowTextField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                        inputFormatters: [_PhoneFormatter()],
                      ),
                    ),
                  ),
                ],
              ),
              if (duplicate == null)
                KitFooter(tr.tmAddFoot)
              else
                KitAlert(
                  warning: true,
                  message: tr.cuDuplicate(duplicate.displayName),
                  actionLabel: tr.cuOpen,
                  onAction: () => openUserDetail(context, duplicate),
                ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: ds.space.xs,
                children: [
                  KitSectionHeader(tr.tmRole),
                  _RoleCard(
                    icon: PhosphorIconsRegular.cashRegister,
                    title: tr.tmRoleCashier,
                    description: tr.tmRoleCashierDesc,
                    selected: _role == 'cashier',
                    onTap: () => setState(() => _role = 'cashier'),
                  ),
                  _RoleCard(
                    icon: PhosphorIconsRegular.usersThree,
                    title: tr.tmRoleManager,
                    description: tr.tmRoleManagerDesc,
                    selected: _role == 'manager',
                    onTap: () => setState(() => _role = 'manager'),
                  ),
                ],
              ),
              if (multiShop)
                KitCard(
                  children: [
                    KitValueRow(
                      label: tr.tmBranch,
                      value: shopName(shops, _shopId) ?? '-',
                      onTap: _pickBranch,
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );

    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: page,
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Semantics(
      button: true,
      selected: selected,
      child: DsPressable(
        onPressed: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: ds.space(14),
            vertical: ds.space(12),
          ),
          decoration: ShapeDecoration(
            color: ds.color.globalBackgroundElevated,
            shape: DsShape.adaptive(
              borderRadius: BorderRadius.circular(ds.space(20)),
              side: BorderSide(
                width: 2,
                color: selected
                    ? ds.brand.brandBackgroundPrimary
                    : ds.color.globalBackgroundElevated,
              ),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: ds.space(12),
            children: [
              KitIconTile(icon),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    KitText(title, size: 16, weight: 700),
                    SizedBox(height: ds.space(2)),
                    KitText(
                      description,
                      size: 13,
                      color: ds.color.globalForegroundSecondary,
                    ),
                  ],
                ),
              ),
              KitCheck(selected),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Edit": the name. The phone is how they sign in and cannot change.
class _UserNameScreen extends StatefulWidget {
  const _UserNameScreen({required this.user});

  final UserData user;

  @override
  State<_UserNameScreen> createState() => _UserNameScreenState();
}

class _UserNameScreenState extends State<_UserNameScreen> {
  late final String _initial = widget.user.fullName?.trim() ?? '';
  late final _nameCtrl = TextEditingController(text: _initial);
  bool _saving = false;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  bool get _changed {
    final name = _nameCtrl.text.trim();
    return name.isNotEmpty && name != _initial;
  }

  Future<void> _save() async {
    final id = widget.user.id;
    if (_saving || id == null || !_changed) return;
    FocusScope.of(context).unfocus();
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    final ok = await runUserSubmit(
      context,
      OnUpdateUser(userId: id, fullName: _nameCtrl.text.trim()),
      successMessage: context.tr.tmUpdated,
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _saved = ok;
    });
    if (ok) navigator.pop();
  }

  Future<void> _confirmDiscard() async {
    final tr = context.tr;
    final navigator = Navigator.of(context);
    final discard = await showDsConfirmSheet(
      context,
      title: tr.cuDiscardTitle,
      message: tr.cuDiscardBody,
      confirmLabel: tr.cuDiscard,
      cancelLabel: tr.cuKeepEditing,
      isDestructive: true,
    );
    if (!discard || !mounted) return;
    setState(() => _saved = true);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;

    final page = DsPage.pushed(
      title: tr.edit,
      trailing: DsButton.primary(
        label: tr.save,
        size: DsButtonSize.md,
        isLoading: _saving,
        onPressed: _changed && !_saving ? _save : null,
      ),
      child: Builder(
        builder: (context) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            ds.space.md,
            DsPage.contentTop(context) + ds.space.xs,
            ds.space.md,
            ds.space.xl3 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: ds.space(10),
            children: [
              KitCard(
                children: [
                  KitFormRow(
                    label: tr.pfName,
                    child: DsRowTextField(
                      controller: _nameCtrl,
                      hint: tr.tmFullName,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.done,
                    ),
                  ),
                  KitFormRow(
                    label: tr.tmPhone,
                    child: KitText(
                      ltrIsolate(formatUserPhone(widget.user.phone)),
                      size: 16,
                    ),
                  ),
                ],
              ),
              KitFooter(tr.tmPhoneLocked),
            ],
          ),
        ),
      ),
    );

    return PopScope(
      canPop: _saved || _nameCtrl.text.trim() == _initial,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: page,
    );
  }
}
