import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/pos/domain/loose_sale_math.dart';
import 'package:amana_pos/features/pos/domain/sale_math.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_format.dart';
import 'package:flutter/widgets.dart';

/// Dukan helper in the product form: sack size + sack cost + profit % give the
/// price and cost per kg. Nothing extra is stored: [onApply] writes the two
/// values into the form's normal cost and price fields.
class PackPricingSection extends StatefulWidget {
  const PackPricingSection({super.key, required this.onApply});

  /// Called with (cost per kg, price per kg), 2-decimal strings, whenever the
  /// three inputs are valid.
  final void Function(String costPerKg, String pricePerKg) onApply;

  @override
  State<PackPricingSection> createState() => _PackPricingSectionState();
}

class _PackPricingSectionState extends State<PackPricingSection> {
  final _kg = TextEditingController();
  final _cost = TextEditingController();
  final _profit = TextEditingController();

  String? _costKg;
  String? _priceKg;

  @override
  void initState() {
    super.initState();
    for (final c in [_kg, _cost, _profit]) {
      c.addListener(_recompute);
    }
  }

  @override
  void dispose() {
    for (final c in [_kg, _cost, _profit]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _positive(String raw) {
    try {
      return ExactDecimal.parse(raw).units > BigInt.zero;
    } on FormatException {
      return false;
    }
  }

  void _recompute() {
    String? cost;
    String? price;
    if (_positive(_kg.text) && _positive(_cost.text)) {
      cost = LooseSaleMath.costPerKg(packKg: _kg.text, packCost: _cost.text);
      final pct = _profit.text.trim().isEmpty ? '0' : _profit.text.trim();
      try {
        price = LooseSaleMath.priceFromProfit(costPerKg: cost, profitPct: pct);
      } on FormatException {
        price = null;
      }
    }
    setState(() {
      _costKg = cost;
      _priceKg = price;
    });
    if (cost != null && price != null) widget.onApply(cost, price);
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final price = _priceKg;
    final cost = _costKg;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DsFormGroup(
          header: tr.lsPackTitle,
          footer: tr.lsPackFooter,
          children: [
            DsFormRow(
              label: tr.lsPackSize,
              child: DsRowTextField(
                controller: _kg,
                hint: '0',
                isNumeric: true,
                inputFormatters: [DsDecimalInputFormatter(maxDecimals: 3)],
                suffix: tr.lsUnitKg,
              ),
            ),
            DsFormRow(
              label: tr.lsPackCost,
              child: DsRowTextField(
                controller: _cost,
                hint: '0',
                isNumeric: true,
                inputFormatters: [DsDecimalInputFormatter(maxDecimals: 2)],
              ),
            ),
            DsFormRow(
              label: tr.lsPackProfit,
              child: DsRowTextField(
                controller: _profit,
                hint: '0',
                isNumeric: true,
                inputFormatters: [DsDecimalInputFormatter(maxDecimals: 2)],
                suffix: '%',
              ),
            ),
          ],
        ),
        DsGap.v(ds.space.md),
        if (price != null && cost != null) ...[
          DsFormGroup(
            footer: tr.p3PackApplied,
            children: [
              DsFormRow(
                label: tr.p3PackCostPerKg,
                child: DsRowValue(formatPrice(cost)),
              ),
              DsFormRow(
                label: tr.p3PackPricePerKg,
                child: DsRowValue(formatPrice(price)),
              ),
            ],
          ),
          DsGap.v(ds.space.md),
          DsFormGroup(
            header: tr.lsExamples,
            children: _examples(tr, price, cost),
          ),
        ] else if (_kg.text.trim().isNotEmpty || _cost.text.trim().isNotEmpty)
          DsFormGroup(
            children: [
              DsFormRow(label: tr.p3PackPricePerKg, child: DsRowValue('—')),
            ],
            footer: tr.p3PackInvalid,
          ),
      ],
    );
  }

  List<Widget> _examples(dynamic tr, String price, String cost) {
    String money(LooseSale? s) => formatPrice(s?.money ?? '0');
    final half = LooseSaleMath.fromGrams(pricePerKg: price, grams: 500);
    final small = LooseSaleMath.fromGrams(pricePerKg: price, grams: 15);
    final buys = LooseSaleMath.fromMoney(pricePerKg: price, money: '20000');
    final perSack =
        (ExactDecimal.parse(price) - ExactDecimal.parse(cost)) *
        ExactDecimal.parse(_kg.text);
    final grams = buys == null ? 0 : LooseSaleMath.gramsOf(buys.kg);

    Widget row(String label, String value) =>
        DsFormRow(label: label, child: DsRowValue(value));

    return [
      row(tr.lsExKg, formatPrice(price)),
      row(tr.lsExHalfKg, money(half)),
      row(tr.lsEx15g, money(small)),
      row(
        tr.lsExBuys(formatPrice('20000')),
        '${formatPrice('$grams')} ${tr.lsUnitG}',
      ),
      row(tr.lsExProfit, formatPrice(perSack.toFixed(0))),
    ];
  }
}
