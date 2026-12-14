import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/pos/domain/sale.dart';
import 'package:amana_pos/features/pos/domain/split_payment.dart';
import 'package:amana_pos/features/shifts/presentation/shift_format.dart';
import 'package:flutter/widgets.dart';

/// Collects the parts of one split sale (cash and Bankak). Returns the parts
/// when confirmed, null when cancelled. The sheet never writes a sale: the
/// checkout button does that.
Future<List<SalePaymentPart>?> showSplitPaymentSheet(
  BuildContext context, {
  required BigInt total,
  required bool bankakReady,
  bool accountEnabled = false,
  String? accountCustomer,
  List<SalePaymentPart> initial = const [],
}) => showDsSheet<List<SalePaymentPart>>(
  context,
  builder: (_) => SplitPaymentSheet(
    total: total,
    bankakReady: bankakReady,
    accountEnabled: accountEnabled,
    accountCustomer: accountCustomer,
    initial: initial,
  ),
);

class SplitPaymentSheet extends StatefulWidget {
  const SplitPaymentSheet({
    super.key,
    required this.total,
    required this.bankakReady,
    this.accountEnabled = false,
    this.accountCustomer,
    this.initial = const [],
  });

  final BigInt total;
  final bool bankakReady;

  /// Show the On account row (the switch is on).
  final bool accountEnabled;

  /// Name of the ticket's customer; null disables the row.
  final String? accountCustomer;
  final List<SalePaymentPart> initial;

  @override
  State<SplitPaymentSheet> createState() => _SplitPaymentSheetState();
}

class _SplitPaymentSheetState extends State<SplitPaymentSheet> {
  late final TextEditingController _cash;
  late final TextEditingController _bankak;
  late final TextEditingController _account;

  @override
  void initState() {
    super.initState();
    String of(String m) {
      for (final p in widget.initial) {
        if (p.method == m) return p.amount;
      }
      return '';
    }

    _cash = TextEditingController(text: of('cash'));
    _bankak = TextEditingController(
      text: widget.bankakReady ? of('bankak') : '',
    );
    _account = TextEditingController(
      text: widget.accountCustomer != null ? of('credit') : '',
    );
  }

  @override
  void dispose() {
    _cash.dispose();
    _bankak.dispose();
    _account.dispose();
    super.dispose();
  }

  SplitEvaluation get _eval => SplitPayment.evaluate(
    total: widget.total,
    cash: normalizeAmountInput(_cash.text),
    bankak: normalizeAmountInput(_bankak.text),
    account: normalizeAmountInput(_account.text),
  );

  void _fill(String row) {
    final v = SplitPayment.fillRest(
      total: widget.total,
      cash: normalizeAmountInput(_cash.text),
      bankak: normalizeAmountInput(_bankak.text),
      account: normalizeAmountInput(_account.text),
      row: row,
    );
    if (v == null) return;
    setState(
      () => (switch (row) {
        'cash' => _cash,
        'credit' => _account,
        _ => _bankak,
      }).text = v,
    );
  }

  Widget _amountRow(
    String row,
    TextEditingController controller,
    bool canFill,
    DsTokens ds,
    String fillLabel,
  ) => Row(
    spacing: ds.space.xs,
    children: [
      DsPressable(
        onPressed: canFill ? () => _fill(row) : null,
        child: DsText.footnote(
          fillLabel,
          color: canFill
              ? ds.brand.brandForegroundPrimary
              : ds.color.globalForegroundTertiary,
        ),
      ),
      Expanded(
        child: DsRowTextField(
          controller: controller,
          hint: '0.00',
          isNumeric: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() {}),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final e = _eval;

    final String label = switch (e.status) {
      SplitStatus.exact => tr.spPaid,
      SplitStatus.over => tr.spOver,
      SplitStatus.invalid => tr.spInvalid,
      SplitStatus.incomplete => tr.spLeft,
    };
    final Color fg = switch (e.status) {
      SplitStatus.exact => ds.color.systemPositiveForegroundPrimary,
      SplitStatus.over ||
      SplitStatus.invalid => ds.color.systemNegativeForegroundPrimary,
      SplitStatus.incomplete => ds.color.systemInfoForegroundPrimary,
    };
    final Color bg = switch (e.status) {
      SplitStatus.exact => ds.color.systemPositiveBackgroundSecondary,
      SplitStatus.over ||
      SplitStatus.invalid => ds.color.systemNegativeBackgroundSecondary,
      SplitStatus.incomplete => ds.color.systemInfoBackgroundSecondary,
    };
    final canFill = e.status == SplitStatus.incomplete;

    return DsOverlay(
      title: tr.spTitle,
      leading: DsButton.ghost(
        label: tr.cancel,
        onPressed: () => Navigator.of(context).pop(),
      ),
      actions: [
        DsButton.primary(
          label: tr.spConfirm,
          onPressed: e.status == SplitStatus.exact
              ? () => Navigator.of(context).pop(e.parts)
              : null,
        ),
      ],
      child: SingleChildScrollView(
        padding: EdgeInsetsDirectional.symmetric(horizontal: ds.space.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: ds.space.sm,
          children: [
            DsFormGroup(
              children: [
                DsFormRow(
                  label: tr.spTotal,
                  child: DsAmount(
                    value: shiftMoney(widget.total),
                    size: DsAmountSize.headline,
                  ),
                ),
                DsFormRow(
                  label: tr.cash,
                  child: _amountRow('cash', _cash, canFill, ds, tr.spFillRest),
                ),
                DsFormRow(
                  label: tr.bankak,
                  child: widget.bankakReady
                      ? _amountRow(
                          'bankak',
                          _bankak,
                          canFill,
                          ds,
                          tr.spFillRest,
                        )
                      : DsText.footnote(
                          tr.spBankakSetup,
                          color: ds.color.systemWarningForegroundPrimary,
                        ),
                ),
                if (widget.accountEnabled)
                  DsFormRow(
                    label: widget.accountCustomer == null
                        ? tr.dtOnAccount
                        : '${tr.dtOnAccount} · ${widget.accountCustomer}',
                    child: widget.accountCustomer != null
                        ? _amountRow(
                            'credit',
                            _account,
                            canFill,
                            ds,
                            tr.spFillRest,
                          )
                        : DsText.footnote(
                            tr.dtNeedCustomer,
                            color: ds.color.systemWarningForegroundPrimary,
                          ),
                  ),
              ],
            ),
            DecoratedBox(
              decoration: ShapeDecoration(
                color: bg,
                shape: DsShape.adaptive(
                  borderRadius: BorderRadius.circular(ds.radius.md),
                ),
              ),
              child: Padding(
                padding: EdgeInsetsDirectional.symmetric(
                  horizontal: ds.space.sm,
                  vertical: ds.space.xs,
                ),
                child: e.status == SplitStatus.invalid
                    ? DsText.subheadline(label, color: fg, weight: 600)
                    : DsAmountRow(
                        label: label,
                        value: shiftMoney(e.left),
                        size: DsAmountSize.subheadline,
                        color: fg,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
