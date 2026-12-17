import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/shifts/domain/cash_expectation.dart';
import 'package:amana_pos/features/shifts/presentation/shift_format.dart';
import 'package:amana_pos/utilities/format.dart';
import 'package:flutter/widgets.dart';

/// What the customer handed over against what is due. Presentation only: the
/// sale total and the recorded payment never change because of it.
class CashTender {
  const CashTender(this.dueCents, this.receivedCents);

  final BigInt dueCents;
  final BigInt? receivedCents;

  bool get entered => receivedCents != null;
  bool get enough => !entered || receivedCents! >= dueCents;
  BigInt get changeCents =>
      entered && enough ? receivedCents! - dueCents : BigInt.zero;
  BigInt get remainingCents =>
      entered && !enough ? dueCents - receivedCents! : BigInt.zero;
}

/// Exact amount first, then the next whole notes above it (500, 1,000, 5,000,
/// 10,000...), without repeats.
List<BigInt> tenderSuggestions(BigInt dueCents) {
  if (dueCents <= BigInt.zero) return const [];
  final out = <BigInt>[dueCents];
  for (final step in [500, 1000, 5000, 10000, 50000]) {
    final unit = BigInt.from(step * 100);
    final up = ((dueCents + unit - BigInt.one) ~/ unit) * unit;
    if (up > dueCents && !out.contains(up)) out.add(up);
    if (out.length == 4) break;
  }
  return out;
}

class CashTenderSection extends StatefulWidget {
  const CashTenderSection({
    super.key,
    required this.dueCents,
    required this.onChanged,
    this.padding,
  });

  final BigInt dueCents;
  final ValueChanged<CashTender> onChanged;
  final EdgeInsetsGeometry? padding;

  @override
  State<CashTenderSection> createState() => _CashTenderSectionState();
}

class _CashTenderSectionState extends State<CashTenderSection> {
  final _ctrl = TextEditingController();

  CashTender get _tender => CashTender(
    widget.dueCents,
    Cents.parse(normalizeAmountInput(_ctrl.text), allowNegative: false),
  );

  void _emit() => widget.onChanged(_tender);

  @override
  void didUpdateWidget(CashTenderSection old) {
    super.didUpdateWidget(old);
    if (old.dueCents != widget.dueCents) {
      // The total moved: a stale amount received must not pass for the new one.
      _ctrl.clear();
      WidgetsBinding.instance.addPostFrameCallback((_) => _emit());
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    // Leaving cash forgets the amount: coming back starts empty, like the field.
    final cb = widget.onChanged;
    final due = widget.dueCents;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => cb(CashTender(due, null)),
    );
    super.dispose();
  }

  void _set(BigInt cents) {
    _ctrl.text = Cents.format(cents).replaceFirst(RegExp(r'\.00$'), '');
    setState(() {});
    _emit();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final t = _tender;
    final suggestions = tenderSuggestions(widget.dueCents);

    return Padding(
      padding: widget.padding ?? EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ds.space.sm,
        children: [
          DsText.subheadline(
            tr.ctReceived,
            color: ds.color.globalForegroundSecondary,
            weight: 600,
          ),
          // Full width: Sudanese totals run to millions.
          DsNumberField(
            expand: true,
            controller: _ctrl,
            placeholder: tr.ctPlaceholder,
            semanticLabel: tr.ctReceived,
            hasError: !t.enough,
            onChanged: (_) {
              setState(() {});
              _emit();
            },
          ),
          if (t.entered && t.enough)
            _Line(
              label: tr.ctChange,
              value: '${shiftMoney(t.changeCents)} ${tr.shUnit}',
              color: ds.color.systemPositiveForegroundPrimary,
            )
          else if (t.entered)
            _Line(
              label: tr.ctRemaining,
              value: '${shiftMoney(t.remainingCents)} ${tr.shUnit}',
              color: ds.color.systemNegativeForegroundPrimary,
            ),
          Wrap(
            spacing: ds.space.xs,
            runSpacing: ds.space.xs,
            children: [
              for (final (i, c) in suggestions.indexed)
                ConstrainedBox(
                  constraints: BoxConstraints(minHeight: ds.space.touch()),
                  child: DsChip.common(
                    i == 0 ? tr.ctExact : AppFormat.money(c.toDouble() / 100),
                    selected: t.receivedCents == c,
                    onTap: () => _set(c),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    // Label above the figure: a 12,000,000.00 value wraps, never an ellipsis.
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DsText.subheadline(label, color: color, weight: 600),
          DsText.title3(value, color: color),
        ],
      ),
    );
  }
}
