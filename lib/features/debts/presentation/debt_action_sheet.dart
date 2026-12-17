import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/shifts/domain/cash_expectation.dart';
import 'package:amana_pos/features/shifts/presentation/shift_format.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/widgets.dart';

import '../domain/debt_service.dart';

enum DebtSheetMode { receive, writeOff }

String debtErrorText(AppLocalizations tr, DebtError e) => switch (e) {
  DebtError.notAllowed => tr.dtErrNotAllowed,
  DebtError.exceedsBalance => tr.dtErrExceeds,
  DebtError.nothingOwed => tr.dtErrNothing,
  DebtError.amountInvalid || DebtError.methodInvalid => tr.dtErrAmount,
  DebtError.noteRequired => tr.dtErrNote,
  DebtError.disabled || DebtError.noSession => tr.dtErrSave,
};

/// Receive a payment against a customer's debt, or write part of it off. The
/// two are different acts: a payment is money received (amount starts as the
/// whole debt); a write-off receives nothing, starts empty, needs a reason and
/// an explicit confirmation. Neither can go above the debt.
Future<void> showDebtActionSheet(
  BuildContext context, {
  required DebtService service,
  required DebtSheetMode mode,
  required String customerId,
  required BigInt balance,
  String customerName = '',
}) => showDsSheet<void>(
  context,
  builder: (_) => DebtActionSheet(
    service: service,
    mode: mode,
    customerId: customerId,
    balance: balance,
    customerName: customerName,
  ),
);

class DebtActionSheet extends StatefulWidget {
  const DebtActionSheet({
    super.key,
    required this.service,
    required this.mode,
    required this.customerId,
    required this.balance,
    this.customerName = '',
  });

  final String customerName;
  final DebtService service;
  final DebtSheetMode mode;
  final String customerId;
  final BigInt balance;

  @override
  State<DebtActionSheet> createState() => _DebtActionSheetState();
}

class _DebtActionSheetState extends State<DebtActionSheet> {
  late final TextEditingController _amount;
  final _note = TextEditingController();
  String _method = 'cash';
  bool _saving = false;
  bool _confirming = false;
  String? _error;

  bool get _receive => widget.mode == DebtSheetMode.receive;

  String get _who => widget.customerName.trim().isEmpty
      ? context.tr.dtCustomer
      : widget.customerName.trim();

  @override
  void initState() {
    super.initState();
    // A payment starts at the whole debt; a write-off never starts filled.
    _amount = TextEditingController(
      text: _receive ? Cents.format(widget.balance) : '',
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  BigInt? get _typed {
    final v = Cents.parse(
      normalizeAmountInput(_amount.text),
      allowNegative: false,
    );
    return v;
  }

  bool get _valid {
    final v = _typed;
    return v != null && v > BigInt.zero && v <= widget.balance;
  }

  BigInt get _half => (widget.balance + BigInt.one) ~/ BigInt.two;

  void _set(BigInt cents) => setState(() {
    _amount.text = Cents.format(cents);
    _error = null;
  });

  bool get _reasoned => _receive || _note.text.trim().isNotEmpty;

  Future<void> _submit() async {
    final tr = context.tr;
    final v = _typed;
    if (_saving || _confirming || v == null || !_valid || !_reasoned) return;
    if (!_receive) {
      _confirming = true;
      final ok = await showDsConfirmSheet(
        context,
        title: tr.dtWriteOffConfirmTitle(shiftMoney(v)),
        message: tr.dtWriteOffConfirmBody(
          _who,
          shiftMoney(widget.balance - v),
          shiftMoney(widget.balance),
        ),
        confirmLabel: tr.dtWriteOffConfirmBtn(shiftMoney(v)),
        cancelLabel: tr.cancel,
        isDestructive: true,
      );
      _confirming = false;
      if (!ok || !mounted || _saving) return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final DebtResult r;
    try {
      r = _receive
          ? await widget.service.receivePayment(
              customerId: widget.customerId,
              amount: v,
              method: _method,
              note: _note.text,
            )
          : await widget.service.writeOff(
              customerId: widget.customerId,
              amount: v,
              note: _note.text,
            );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = tr.dtErrSave;
      });
      return;
    }
    if (!mounted) return;
    switch (r) {
      case DebtDone(:final balanceAfter):
        final zero = balanceAfter == BigInt.zero;
        final left = shiftMoney(balanceAfter);
        final amount = shiftMoney(v);
        if (_receive) {
          GlobalSnackBar.showSuccess(
            message: zero
                ? tr.dtDoneSettledFrom(amount, _who)
                : tr.dtDoneReceivedFrom(amount, _who, left),
          );
        } else {
          // A write-off is not a collection: shown as information, not a win.
          GlobalSnackBar.show(
            message: zero
                ? tr.dtDoneWrittenOffAll(amount, _who)
                : tr.dtDoneWrittenOffFor(amount, _who, left),
          );
        }
        Navigator.of(context).pop();
      case DebtFailed(:final error):
        setState(() {
          _saving = false;
          _error = debtErrorText(tr, error);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final typed = _typed;
    final over = typed != null && typed > widget.balance;

    Widget? banner;
    if (_error != null) {
      banner = DsInlineAlert.negative(message: _error!);
    } else if (over) {
      banner = DsInlineAlert.negative(
        message: tr.dtOverBalance(shiftMoney(widget.balance)),
      );
    } else if (_valid) {
      final left = widget.balance - typed!;
      final zero = left == BigInt.zero;
      banner = zero
          ? DsInlineAlert.positive(message: tr.dtAfterZero)
          : DsInlineAlert.info(message: tr.dtAfterLeft(shiftMoney(left)));
    }

    final canGo = _valid && _reasoned && !_saving;
    final title = _receive ? tr.dtReceive : tr.dtWriteOffTitle;

    return DsOverlay(
      title: title,
      leading: DsButton.ghost(
        label: tr.cancel,
        onPressed: () {
          if (!_saving) Navigator.of(context).pop();
        },
      ),
      actions: [
        DsButton.primary(
          isDestructive: !_receive,
          label: _receive
              ? (_valid ? tr.dtBtnReceive(shiftMoney(typed!)) : tr.dtReceive)
              : tr.dtWriteOffReview,
          isLoading: _saving,
          onPressed: canGo ? _submit : null,
        ),
      ],
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: ds.space.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: ds.space.sm,
          children: [
            DsText.headline(_who),
            DsText.subheadline(
              tr.dtSheetOwes(_who, shiftMoney(widget.balance)),
              color: ds.color.globalForegroundSecondary,
            ),
            if (!_receive) DsInlineAlert.warning(message: tr.dtWriteOffWarn),
            DsFormGroup(
              children: [
                DsFormRow(
                  label: _receive ? tr.dtAmount : tr.dtWriteOffAmount,
                  child: DsRowTextField(
                    controller: _amount,
                    hint: '0.00',
                    isNumeric: true,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => setState(() => _error = null),
                  ),
                ),
                if (!_receive)
                  DsFormRow(
                    label: tr.dtWriteOffReason,
                    child: DsRowTextField(
                      controller: _note,
                      hint: tr.dtWriteOffReasonHint,
                      onChanged: (_) => setState(() => _error = null),
                    ),
                  ),
              ],
            ),
            Wrap(
              spacing: ds.space.xs,
              children: [
                if (_receive) ...[
                  DsChip.common(
                    tr.dtFull(shiftMoney(widget.balance)),
                    selected: typed == widget.balance,
                    onTap: () => _set(widget.balance),
                  ),
                  if (_half != widget.balance)
                    DsChip.common(
                      tr.dtHalf(shiftMoney(_half)),
                      selected: typed == _half,
                      onTap: () => _set(_half),
                    ),
                ] else
                  // Forgiving the lot is a choice made here, never a default,
                  // and there is no half preset: it would look like a payment.
                  DsChip.common(
                    tr.dtWriteOffWhole(shiftMoney(widget.balance)),
                    selected: typed == widget.balance,
                    onTap: () => _set(widget.balance),
                  ),
              ],
            ),
            if (_receive) ...[
              DsText.footnote(
                tr.dtMethodLabel,
                color: ds.color.globalForegroundSecondary,
              ),
              DsSegmentedControl(
                segments: [DsSegment(tr.cash), DsSegment(tr.bankak)],
                selectedIndex: _method == 'cash' ? 0 : 1,
                onChanged: (i) =>
                    setState(() => _method = i == 0 ? 'cash' : 'bankak'),
              ),
            ],
            ?banner,
          ],
        ),
      ),
    );
  }
}
