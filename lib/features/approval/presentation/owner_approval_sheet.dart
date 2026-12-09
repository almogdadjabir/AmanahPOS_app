import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/approval/domain/owner_approval_service.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The gate for risky actions. Owners and managers pass straight through; a
/// cashier needs the owner's PIN, typed here. One approval = one action.
/// True = go ahead.
Future<bool> ensureOwnerApproval(
  BuildContext context, {
  required String what,
  OwnerApprovalService? service,
}) async {
  final perms = context.read<AuthBloc>().state.permissions;
  if (!perms.isCashier) return true;
  final ok = await showDsSheet<bool>(
    context,
    builder: (_) => OwnerApprovalSheet(
      what: what,
      service: service ?? getIt<OwnerApprovalService>(),
    ),
  );
  return ok == true;
}

class OwnerApprovalSheet extends StatefulWidget {
  const OwnerApprovalSheet({
    super.key,
    required this.what,
    required this.service,
  });

  final String what;
  final OwnerApprovalService service;

  @override
  State<OwnerApprovalSheet> createState() => _OwnerApprovalSheetState();
}

class _OwnerApprovalSheetState extends State<OwnerApprovalSheet> {
  String _pin = '';
  String? _error;
  bool _locked = false;
  bool _noOwner = false;
  bool _busy = false;

  Future<void> _digit(String d) async {
    if (_busy || _locked || _pin.length >= 4) return;
    setState(() {
      _pin += d;
      _error = null;
    });
    if (_pin.length < 4) return;
    _busy = true;
    final tr = context.tr;
    final navigator = Navigator.of(context);
    final ApprovalResult r;
    try {
      r = await widget.service.check(_pin);
    } catch (_) {
      // A failed check must not leave the keypad dead: clear and retry.
      _busy = false;
      if (mounted) setState(() => _pin = '');
      return;
    }
    _busy = false;
    if (!mounted) return;
    switch (r) {
      case Approved():
        navigator.pop(true);
      case WrongPin(:final triesLeft):
        setState(() {
          _pin = '';
          _error = tr.oaWrong(triesLeft);
        });
      case Locked(:final seconds):
        setState(() {
          _pin = '';
          _locked = true;
          _error = tr.oaLocked(seconds);
        });
      case NoOwnerPin():
        setState(() {
          _pin = '';
          _noOwner = true;
        });
    }
  }

  void _back() {
    if (_busy || _pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;

    if (_noOwner) {
      return DsOverlay(
        title: tr.oaTitle,
        actions: [
          DsButton.primary(
            label: tr.oaOk,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
        child: Padding(
          padding: EdgeInsets.all(ds.space.md),
          child: DsText.callout(
            tr.oaNoOwner,
            align: TextAlign.center,
            color: ds.color.systemWarningForegroundPrimary,
          ),
        ),
      );
    }

    return DsOverlay(
      title: tr.oaTitle,
      leading: DsButton.neutral(
        icon: PhosphorIconsRegular.x,
        semanticLabel: tr.cancel,
        size: DsButtonSize.md,
        onPressed: () => Navigator.of(context).pop(false),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: ds.space.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DsText.callout(
              tr.oaAsk(widget.what),
              align: TextAlign.center,
              color: ds.color.globalForegroundSecondary,
            ),
            DsGap.v(ds.space.md),
            DsPinField(value: _pin, errorText: _error),
            DsGap.v(ds.space.md),
            DsKeypad(
              onDigit: _locked ? null : _digit,
              onBackspace: _locked || _pin.isEmpty ? null : _back,
              backspaceSemanticLabel: tr.delete,
            ),
          ],
        ),
      ),
    );
  }
}
