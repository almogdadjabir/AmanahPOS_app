import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/responsive/adaptive_sheet.dart';
import 'package:amana_pos/features/sales_history/data/models/sale_history_item.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Lines of the sale as tick rows. A selected line grows a stepper row.
class ReturnLinesCard extends StatelessWidget {
  final SaleHistoryItem sale;
  final Map<String, double> selected;
  final ValueChanged<String> onToggle;
  final void Function(String lineId, double quantity) onQuantity;

  const ReturnLinesCard({
    super.key,
    required this.sale,
    required this.selected,
    required this.onToggle,
    required this.onQuantity,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final radius = BorderRadius.circular(ds.radius.lg);
    final lines = sale.items;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ds.color.globalBackgroundElevated,
        borderRadius: radius,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Column(
          children: [
            for (var i = 0; i < lines.length; i++) ...[
              _LineRow(
                sale: sale,
                line: lines[i],
                quantity: selected[lines[i].lineId],
                onToggle: () => onToggle(lines[i].lineId),
                onQuantity: (q) => onQuantity(lines[i].lineId, q),
              ),
              if (i < lines.length - 1)
                Padding(
                  padding: EdgeInsetsDirectional.only(start: ds.space.md),
                  child: const DsDivider(),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LineRow extends StatelessWidget {
  final SaleHistoryItem sale;
  final SaleHistoryLineItem line;
  final double? quantity;
  final VoidCallback onToggle;
  final ValueChanged<double> onQuantity;

  const _LineRow({
    required this.sale,
    required this.line,
    required this.quantity,
    required this.onToggle,
    required this.onQuantity,
  });

  bool get _gone => line.returnableQuantity <= 0;
  bool get _on => quantity != null;
  double get _step => line.quantity % 1 != 0 ? 0.5 : 1;

  /// A quantity with its unit when the item is weighed or measured.
  String _amount(double q) => line.isMeasured && line.unit.isNotEmpty
      ? '${saleQty(q)} ${line.unit}'
      : saleQty(q);

  /// [_amount] inside a sentence: kept left to right in Arabic.
  String _isolated(double q) => '\u2066${_amount(q)}\u2069';

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final name = line.productName.trim().isEmpty
        ? tr.product
        : line.productName.trim();
    var sold = line.returnedQuantity > 0
        ? tr.rtSoldReturned(
            _isolated(line.quantity),
            saleQty(line.returnedQuantity),
          )
        : tr.rtSold(_isolated(line.quantity));
    if (line.quantity != 1) {
      final per = line.isMeasured && line.unit.isNotEmpty
          ? ' / ${line.unit}'
          : ' ×';
      sold = '$sold · \u202A${saleNumber(line.unitPrice)}$per\u202C';
    }
    // What goes back: for the picked quantity, else for all that is left.
    final money = _gone
        ? line.subtotal
        : sale.refundFor(line, quantity ?? line.returnableQuantity);

    final row = Container(
      constraints: BoxConstraints(minHeight: ds.space(64)),
      color: _on ? ds.brand.brandBackgroundSecondary : null,
      padding: EdgeInsets.symmetric(horizontal: ds.space.md),
      child: Row(
        spacing: ds.space.sm,
        children: [
          DsCheckbox(value: _on, onChanged: _gone ? null : (_) => onToggle()),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                DsText.callout(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                DsText.footnote(sold, color: ds.color.globalForegroundTertiary),
              ],
            ),
          ),
          Directionality(
            textDirection: TextDirection.ltr,
            child: DsText.body(
              _on ? '−${saleNumber(money)}' : saleNumber(money),
              color: _on ? ds.color.systemNegativeForegroundPrimary : null,
            ),
          ),
        ],
      ),
    );

    final tappable = _gone
        ? Opacity(opacity: DsOpacity.o50, child: row)
        : DsPressable(onPressed: onToggle, child: row);

    if (!_on) return tappable;

    final q = quantity!;
    final min = _step;
    final max = line.returnableQuantity;
    return Column(
      children: [
        tappable,
        Container(
          color: ds.brand.brandBackgroundSecondary,
          padding: EdgeInsetsDirectional.fromSTEB(
            ds.space(52),
            ds.space.xs,
            ds.space.md,
            ds.space.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DsText.subheadline(
                      tr.rtQuantity,
                      color: ds.color.globalForegroundSecondary,
                    ),
                    DsText.footnote(
                      tr.rtUpTo(_isolated(max)),
                      color: ds.color.globalForegroundTertiary,
                    ),
                  ],
                ),
              ),
              _Stepper(
                quantity: q,
                label: _amount(q),
                typed: line.isMeasured,
                canMinus: q > min,
                canPlus: q < max,
                onMinus: () => onQuantity(q - _step < min ? min : q - _step),
                onPlus: () => onQuantity(q + _step > max ? max : q + _step),
                onTapNumber: () async {
                  final v = await showAdaptivePanel<double>(
                    context,
                    builder: (_) => _QtyEntrySheet(
                      initial: q,
                      max: max,
                      maxLabel: _isolated(max),
                    ),
                  );
                  if (v != null) onQuantity(v);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Stepper extends StatelessWidget {
  final double quantity;
  final String label;
  final bool typed;
  final bool canMinus;
  final bool canPlus;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final VoidCallback onTapNumber;

  const _Stepper({
    required this.quantity,
    required this.label,
    required this.typed,
    required this.canMinus,
    required this.canPlus,
    required this.onMinus,
    required this.onPlus,
    required this.onTapNumber,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    Widget btn(IconData icon, bool enabled, VoidCallback onTap) => DsPressable(
      onPressed: enabled ? onTap : null,
      child: SizedBox(
        width: ds.space(40),
        height: ds.space(36),
        child: Center(
          child: DsIcon(
            icon,
            size: 18,
            color: enabled
                ? ds.brand.brandForegroundPrimary
                : ds.color.globalForegroundDisabled,
          ),
        ),
      ),
    );

    return Container(
      height: ds.space(36),
      decoration: BoxDecoration(
        color: ds.color.globalBackgroundElevated,
        borderRadius: BorderRadius.circular(ds.radius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(PhosphorIconsRegular.minus, canMinus, onMinus),
          DsPressable(
            onPressed: typed ? onTapNumber : null,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: ds.space(44)),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: DsText.headline(
                  label,
                  align: TextAlign.center,
                  color: typed
                      ? ds.brand.brandForegroundPrimary
                      : ds.color.globalForegroundPrimary,
                ),
              ),
            ),
          ),
          btn(PhosphorIconsRegular.plus, canPlus, onPlus),
        ],
      ),
    );
  }
}

/// Type an exact quantity (weighed items).
class _QtyEntrySheet extends StatefulWidget {
  final double initial;
  final double max;
  final String maxLabel;

  const _QtyEntrySheet({
    required this.initial,
    required this.max,
    required this.maxLabel,
  });

  @override
  State<_QtyEntrySheet> createState() => _QtyEntrySheetState();
}

class _QtyEntrySheetState extends State<_QtyEntrySheet> {
  late final TextEditingController _ctrl = TextEditingController(
    text: saleQty(widget.initial),
  );

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _done() {
    final v = double.tryParse(_ctrl.text.replaceAll(',', '.'));
    Navigator.of(context).pop(v);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ds.space.sm,
      children: [
        DsText.headline(tr.rtQuantity, align: TextAlign.center),
        DsText.footnote(
          tr.rtUpTo(widget.maxLabel),
          align: TextAlign.center,
          color: ds.color.globalForegroundTertiary,
        ),
        Directionality(
          textDirection: TextDirection.ltr,
          child: DsTextInput(
            label: tr.rtQuantity,
            controller: _ctrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            onSubmitted: (_) => _done(),
          ),
        ),
        DsButton.primary(label: tr.done, onPressed: _done),
      ],
    );
  }
}
