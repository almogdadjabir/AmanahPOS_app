import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/cart/presentation/discount_preset_chips.dart';
import 'package:amana_pos/features/pos/domain/cart_discount.dart';
import 'package:amana_pos/features/shifts/presentation/shift_format.dart';
import 'package:flutter/widgets.dart';

/// What the sheet gives back: [discount] null means "remove it". The sheet
/// itself returns null when it is cancelled.
class DiscountChoice {
  const DiscountChoice(this.discount);
  final CartDiscount? discount;
}

/// Percent or amount off [baseCents] (a cart line or the whole sale). Shows the
/// new total as you type; a discount above 100% or above the base is refused.
Future<DiscountChoice?> showDiscountSheet(
  BuildContext context, {
  required String title,
  String? subtitle,
  required BigInt baseCents,
  CartDiscount? initial,
}) => showDsSheet<DiscountChoice>(
  context,
  builder: (_) => DiscountSheet(
    title: title,
    subtitle: subtitle,
    baseCents: baseCents,
    initial: initial,
  ),
);

class DiscountSheet extends StatefulWidget {
  const DiscountSheet({
    super.key,
    required this.title,
    this.subtitle,
    required this.baseCents,
    this.initial,
  });

  final String title;
  final String? subtitle;
  final BigInt baseCents;
  final CartDiscount? initial;

  @override
  State<DiscountSheet> createState() => _DiscountSheetState();
}

class _DiscountSheetState extends State<DiscountSheet> {
  late DiscountKind _kind;
  late final TextEditingController _value;

  @override
  void initState() {
    super.initState();
    _kind = widget.initial?.kind ?? DiscountKind.percent;
    _value = TextEditingController(text: widget.initial?.value ?? '');
  }

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  String get _typed => normalizeAmountInput(_value.text).trim();

  DiscountProblem? get _problem =>
      CartDiscount.check(_kind, _typed, widget.baseCents);

  bool get _ready => _typed.isNotEmpty && _problem == null;

  CartDiscount _make() => _kind == DiscountKind.percent
      ? CartDiscount.percent(_typed)
      : CartDiscount.amount(_typed);

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final problem = _typed.isEmpty ? null : _problem;

    String? line;
    var isError = false;
    if (problem != null) {
      isError = true;
      line = switch (problem) {
        DiscountProblem.notANumber || DiscountProblem.zero => tr.dcErrNumber,
        DiscountProblem.overBase =>
          _kind == DiscountKind.percent
              ? tr.dcErrPercent
              : tr.dcErrAmount(shiftMoney(widget.baseCents)),
      };
    } else if (_ready) {
      final cut = _make().cutOf(widget.baseCents);
      line = tr.dcNewTotal(shiftMoney(widget.baseCents - cut));
    }

    final applyLabel = !_ready
        ? tr.dcDiscount
        : _kind == DiscountKind.percent
        ? tr.dcApplyPercent(_typed)
        : tr.dcApplyAmount(shiftMoney(_make().cutOf(widget.baseCents)));

    return DsOverlay(
      title: widget.title,
      leading: DsButton.ghost(
        label: tr.cancel,
        onPressed: () => Navigator.of(context).pop(),
      ),
      trailing: widget.initial == null
          ? null
          : DsButton.ghost(
              label: tr.dcRemove,
              isDestructive: true,
              onPressed: () =>
                  Navigator.of(context).pop(const DiscountChoice(null)),
            ),
      actions: [
        DsButton.primary(
          label: applyLabel,
          onPressed: _ready
              ? () => Navigator.of(context).pop(DiscountChoice(_make()))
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
            if (widget.subtitle != null)
              DsText.subheadline(
                widget.subtitle!,
                color: ds.color.globalForegroundTertiary,
                align: TextAlign.center,
              ),
            DsSegmentedControl(
              selectedIndex: _kind == DiscountKind.percent ? 0 : 1,
              onChanged: (i) => setState(
                () =>
                    _kind = i == 0 ? DiscountKind.percent : DiscountKind.amount,
              ),
              segments: [DsSegment(tr.dcPercent), DsSegment(tr.dcAmount)],
            ),
            DsFormGroup(
              children: [
                DsFormRow(
                  label: _kind == DiscountKind.percent
                      ? tr.dcPercentOff
                      : tr.dcAmountOff,
                  child: DsRowTextField(
                    controller: _value,
                    hint: _kind == DiscountKind.percent ? '10' : '0.00',
                    isNumeric: true,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            if (_kind == DiscountKind.percent)
              DiscountPresetChips(
                typed: _typed,
                onPick: (p) => setState(() => _value.text = '$p'),
              ),
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: ds.space(34)),
              child: line == null
                  ? const SizedBox.shrink()
                  : isError
                  ? DsInlineAlert.negative(message: line)
                  : DsInlineAlert.positive(message: line),
            ),
          ],
        ),
      ),
    );
  }
}
