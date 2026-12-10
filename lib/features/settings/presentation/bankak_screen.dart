import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/settings/data/models/update_profile_request_dto.dart';
import 'package:amana_pos/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:amana_pos/features/settings/presentation/widgets/settings_widgets.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Set up, change or remove the Bankak account used for Bankak sales.
class BankakScreen extends StatefulWidget {
  const BankakScreen({super.key});

  @override
  State<BankakScreen> createState() => _BankakScreenState();
}

class _BankakScreenState extends State<BankakScreen> {
  final _ctrl = TextEditingController();
  late final String _initial;
  bool _saving = false;

  bool get _has => _initial.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _initial =
        context
            .read<AuthBloc>()
            .state
            .profile
            ?.bankakAccount
            ?.accountNumber
            ?.trim() ??
        '';
    _ctrl.text = _initial;
    _ctrl.addListener(_refresh);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  bool get _canSave {
    final v = _ctrl.text.trim();
    return v != _initial && v.length >= 6 && v.length <= 20;
  }

  Future<void> _submit(String number) async {
    if (_saving) return;
    final tr = context.tr;
    final bloc = context.read<SettingsBloc>();
    final profile = context.read<AuthBloc>().state.profile;
    final email = profile?.email?.trim() ?? '';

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
          fullName: profile?.fullName ?? '',
          email: email.isEmpty ? null : email,
          bankakAccountNumber: number,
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

  Future<void> _confirmRemove() async {
    final tr = context.tr;
    final confirmed = await showDsActionSheet(
      context,
      message: tr.bkRemoveBody,
      actionLabel: tr.bkRemove,
      cancelLabel: tr.cancel,
      isDestructive: true,
    );
    if (confirmed && mounted) await _submit('');
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;

    return DsPage.pushed(
      title: tr.bkTitle,
      trailing: DsButton.primary(
        label: tr.save,
        size: DsButtonSize.md,
        isLoading: _saving,
        onPressed: _canSave && !_saving
            ? () => _submit(_ctrl.text.trim())
            : null,
      ),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          ds.space.md,
          DsPage.contentTop(context) + ds.space.md,
          ds.space.md,
          ds.space.xl3 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: ds.space.xl,
          children: [
            const Center(
              child: DsBeautifulIcon(
                PhosphorIconsFill.bank,
                tone: DsBeautifulIconTone.negative,
                size: DsBeautifulIconSize.lg,
              ),
            ),
            DsFormGroup(
              footer: tr.bkFoot,
              children: [
                DsFormRow(
                  label: '${tr.bkAccountNumber} *',
                  child: DsRowTextField(
                    controller: _ctrl,
                    hint: '1234 5678',
                    isNumeric: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(20),
                    ],
                  ),
                ),
              ],
            ),
            if (_has)
              SettingsDestructiveRow(
                label: tr.bkRemove,
                onTap: _saving ? null : _confirmRemove,
              ),
          ],
        ),
      ),
    );
  }
}
