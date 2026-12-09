import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/business/presentation/widgets/business_brand.dart';
import 'package:amana_pos/features/settings/data/models/update_profile_request_dto.dart';
import 'package:amana_pos/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:amana_pos/features/settings/presentation/widgets/business_hero.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Edit your name and email. Phone and role are read-only: sign-in is tied
/// to the phone number.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  late final String _initialName;
  late final String _initialEmail;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = context.read<AuthBloc>().state.profile;
    _initialName = profile?.fullName?.trim() ?? '';
    _initialEmail = profile?.email?.trim() ?? '';
    _nameCtrl.text = _initialName;
    _emailCtrl.text = _initialEmail;
    _nameCtrl.addListener(_refresh);
    _emailCtrl.addListener(_refresh);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  bool get _canSave {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return false;
    return name != _initialName || _emailCtrl.text.trim() != _initialEmail;
  }

  Future<void> _save() async {
    if (_saving || !_canSave) return;
    final tr = context.tr;
    final bloc = context.read<SettingsBloc>();
    final bankak = context
        .read<AuthBloc>()
        .state
        .profile
        ?.bankakAccount
        ?.accountNumber;

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final result = bloc.stream.firstWhere(
      (s) =>
          s.submitStatus == SettingsSubmitStatus.success ||
          s.submitStatus == SettingsSubmitStatus.failure,
    );
    bloc.add(
      OnUpdateProfile(
        dto: UpdateProfileRequestDto(
          fullName: _nameCtrl.text.trim(),
          email: _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
          bankakAccountNumber: bankak,
        ),
      ),
    );
    final state = await result;
    if (!mounted) return;

    if (state.submitStatus == SettingsSubmitStatus.success) {
      Navigator.of(context).pop();
      GlobalSnackBar.show(message: tr.profileUpdatedSuccess, isInfo: true);
      return;
    }

    setState(() => _saving = false);
    GlobalSnackBar.show(
      message: state.submitError ?? tr.profileUpdateFailed,
      isError: true,
      isAutoDismiss: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final profile = context.read<AuthBloc>().state.profile;
    final perms = context.read<AuthBloc>().state.permissions;
    final name = _nameCtrl.text.trim();
    final role = perms.isOwner
        ? tr.mrRoleOwner
        : perms.isManager
        ? tr.mrRoleManager
        : tr.mrRoleCashier;

    Widget lock() => DsIcon(
      PhosphorIconsRegular.lock,
      size: ds.space.md,
      color: ds.color.globalForegroundTertiary,
    );

    return DsPage.pushed(
      title: tr.prfTitle,
      trailing: DsButton.primary(
        label: tr.save,
        size: DsButtonSize.md,
        isLoading: _saving,
        onPressed: _canSave && !_saving ? _save : null,
      ),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          ds.space.md,
          MediaQuery.paddingOf(context).top,
          ds.space.md,
          ds.space.xl3 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: ds.space.xl,
          children: [
            Builder(
              builder: (context) {
                final business = watchBusiness(context);
                return BusinessHero(
                  name: name.isEmpty ? business?.name : name,
                  logoUrl: business?.logo,
                );
              },
            ),
            DsFormGroup(
              children: [
                DsFormRow(
                  label: '${tr.prfFullName} *',
                  child: DsRowTextField(
                    controller: _nameCtrl,
                    hint: tr.prfFullName,
                    textCapitalization: TextCapitalization.words,
                  ),
                ),
                DsFormRow(
                  label: tr.prfEmail,
                  child: DsRowTextField(
                    controller: _emailCtrl,
                    hint: tr.fmOptional,
                    isNumeric: true,
                    keyboardType: TextInputType.emailAddress,
                    textCapitalization: TextCapitalization.none,
                  ),
                ),
              ],
            ),
            DsFormGroup(
              footer: tr.prfPhoneFoot,
              children: [
                DsFormRow(
                  label: tr.prfPhone,
                  child: Row(
                    spacing: ds.space.xs,
                    children: [
                      Expanded(
                        child: DsRowValue(
                          profile?.phone?.trim() ?? '',
                          isNumeric: true,
                        ),
                      ),
                      lock(),
                    ],
                  ),
                ),
                DsFormRow(
                  label: tr.prfRole,
                  child: Row(
                    spacing: ds.space.xs,
                    children: [
                      Expanded(child: DsRowValue(role)),
                      lock(),
                    ],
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
