import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/pos/data/model/pos_cart_item.dart';
import 'package:amana_pos/features/pos/domain/loose_sale_math.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/features/pos/presentation/widgets/loose_format.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_format.dart';
import 'package:flutter/material.dart' show Material, MaterialType;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Dukan: sell a kg product by amount ("give me 2,000 worth") or by weight.
///
/// Opens full screen, growing out of [fromRect] (the tapped control), so the
/// whole keypad is on screen with no scrolling. Adds, or when [editing]
/// replaces, the product's loose cart line.
Future<void> showLooseSaleEntry(
  BuildContext context, {
  required ProductData product,
  required String currency,
  required Rect fromRect,
  PosCartItem? editing,
}) {
  final bloc = context.read<PosBloc>();
  final still = MediaQuery.disableAnimationsOf(context);
  return Navigator.of(context).push<void>(
    PageRouteBuilder<void>(
      opaque: false,
      transitionDuration: still ? Duration.zero : DsMorphOverlay.openDuration,
      reverseTransitionDuration: still
          ? Duration.zero
          : DsMorphOverlay.closeDuration,
      pageBuilder: (_, animation, _) => _LooseSaleRoute(
        animation: animation,
        fromRect: fromRect,
        product: product,
        editing: editing,
        currency: currency,
        onAdd: (sale) => bloc.add(PosAddLoose(product, sale)),
      ),
      transitionsBuilder: (_, _, _, child) => child,
    ),
  );
}

/// The rect of [context]'s widget on screen, for the morph origin.
Rect looseOriginOf(BuildContext context) {
  final box = context.findRenderObject() as RenderBox?;
  if (box == null || !box.hasSize) return Rect.zero;
  return box.localToGlobal(Offset.zero) & box.size;
}

class _LooseSaleRoute extends StatefulWidget {
  const _LooseSaleRoute({
    required this.animation,
    required this.fromRect,
    required this.product,
    required this.editing,
    required this.currency,
    required this.onAdd,
  });

  final Animation<double> animation;
  final Rect fromRect;
  final ProductData product;
  final PosCartItem? editing;
  final String currency;
  final ValueChanged<LooseSale> onAdd;

  @override
  State<_LooseSaleRoute> createState() => _LooseSaleRouteState();
}

class _LooseSaleRouteState extends State<_LooseSaleRoute> {
  // Starts closed and flips just after mount so every rise actually runs.
  bool _open = false;
  Timer? _openTimer;

  @override
  void initState() {
    super.initState();
    _openTimer = Timer(const Duration(milliseconds: 30), () {
      if (mounted) setState(() => _open = true);
    });
  }

  @override
  void dispose() {
    _openTimer?.cancel();
    super.dispose();
  }

  void _close() {
    _openTimer?.cancel();
    setState(() => _open = false);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Material(
        type: MaterialType.transparency,
        child: DsMorphOverlay(
          animation: widget.animation,
          from: widget.fromRect,
          fromRadius: ds.radius.xl,
          child: LooseSalePanel(
            product: widget.product,
            editing: widget.editing,
            currency: widget.currency,
            revealed: _open,
            onClose: _close,
            onAdd: widget.onAdd,
          ),
        ),
      ),
    );
  }
}

/// The full-screen content: everything fits one screen, nothing scrolls.
class LooseSalePanel extends StatefulWidget {
  const LooseSalePanel({
    super.key,
    required this.product,
    required this.onAdd,
    required this.onClose,
    this.editing,
    this.currency = '',
    this.revealed = true,
  });

  final ProductData product;
  final PosCartItem? editing;
  final String currency;
  final bool revealed;
  final VoidCallback onClose;
  final ValueChanged<LooseSale> onAdd;

  @override
  State<LooseSalePanel> createState() => _LooseSalePanelState();
}

class _LooseSalePanelState extends State<LooseSalePanel> {
  static const int _maxDigits = 7;

  bool _byMoney = true;
  String _text = '';

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    if (e != null && e.isLoose) {
      _byMoney = false;
      _text = '${LooseSaleMath.gramsOf(e.looseKg!)}';
    }
  }

  String get _price => widget.product.price?.trim() ?? '';

  LooseSale? get _sale {
    final n = int.tryParse(_text) ?? 0;
    if (n <= 0) return null;
    return _byMoney
        ? LooseSaleMath.fromMoney(pricePerKg: _price, money: _text)
        : LooseSaleMath.fromGrams(pricePerKg: _price, grams: n);
  }

  bool get _hasPrice =>
      LooseSaleMath.fromGrams(pricePerKg: _price, grams: 1000) != null;

  double? get _stockLeft {
    if (widget.product.trackInventory == false) return null;
    return widget.product.stockLevel ?? 0;
  }

  bool _overStock(LooseSale s) {
    final left = _stockLeft;
    return left != null && (double.tryParse(s.kg) ?? 0) > left;
  }

  void _digit(String d) {
    if (_text.length >= _maxDigits) return;
    HapticFeedback.selectionClick();
    setState(() => _text = (_text + d).replaceFirst(RegExp(r'^0+'), ''));
  }

  void _back() {
    if (_text.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _text = _text.substring(0, _text.length - 1));
  }

  void _setMode(bool byMoney) => setState(() {
    _byMoney = byMoney;
    _text = '';
  });

  Widget _rise(int delayMs, Widget child) => DsRise(
    revealed: widget.revealed,
    delay: Duration(milliseconds: delayMs),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final sale = _sale;
    final over = sale != null && _overStock(sale);
    final canAdd = sale != null && !over;
    final n = int.tryParse(_text) ?? 0;
    final h = MediaQuery.sizeOf(context).height;
    final rowH = h < 700 ? 54.0 : (h < 820 ? 62.0 : 72.0);
    final bottom = MediaQuery.paddingOf(context).bottom;

    final chips = _byMoney
        ? [
            for (final v in const [500, 1000, 2000, 5000, 10000])
              (formatPrice('$v'), v),
          ]
        : [
            (tr.lsChip50, 50),
            (tr.lsChip100, 100),
            (tr.lsChipQuarter, 250),
            (tr.lsChipHalf, 500),
            (tr.lsChipKg, 1000),
          ];

    final addLabel = sale == null
        ? tr.lsAddToCart
        : widget.editing != null
        ? tr.lsUpdateAmt(formatPrice(sale.money))
        : tr.lsAddToCartAmt(formatPrice(sale.money));

    final bigText = n == 0
        ? '0'
        : _byMoney
        ? formatPrice(_text)
        : '$n';
    final bigUnit = _byMoney ? widget.currency : tr.lsUnitG;
    final bigSize = bigText.length <= 6 ? 64.0 : 52.0;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          ds.space.md,
          ds.space.xs,
          ds.space.md,
          bottom <= 0 ? 16 : bottom,
        ),
        child: Column(
          children: [
            _rise(60, _header(context)),
            SizedBox(height: ds.space.sm),
            if (!_hasPrice)
              Expanded(
                child: Center(
                  child: DsInlineAlert.negative(message: tr.lsNoPrice),
                ),
              )
            else ...[
              _rise(
                100,
                DsSegmentedControl(
                  selectedIndex: _byMoney ? 0 : 1,
                  onChanged: (i) => _setMode(i == 0),
                  segments: [
                    DsSegment(tr.lsByAmount),
                    DsSegment(tr.lsByWeight),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (_, c) => Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(
                        width: c.maxWidth,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          spacing: ds.space.xs,
                          children: [
                            DsText.subheadline(
                              _byMoney ? tr.lsPaidLabel : tr.lsWeightLabel,
                              color: ds.color.globalForegroundTertiary,
                              align: TextAlign.center,
                            ),
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: Center(
                                child: DsAmountText(
                                  bigText,
                                  currency: bigUnit,
                                  size: bigSize,
                                  currencySize: 22,
                                  gap: 8,
                                  color: n > 0
                                      ? ds.color.globalForegroundPrimary
                                      : ds.color.globalForegroundDisabled,
                                ),
                              ),
                            ),
                            _AnswerBox(
                              label: _byMoney
                                  ? tr.lsPutOnScale
                                  : tr.lsAskCustomer,
                              value: sale == null
                                  ? '0'
                                  : _byMoney
                                  ? looseWeightLabel(
                                      sale.kg,
                                      unitG: tr.lsUnitG,
                                      unitKg: tr.lsUnitKg,
                                    )
                                  : '${formatPrice(sale.money)} ${widget.currency}'
                                        .trim(),
                              warning: over,
                            ),
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: ds.space(36),
                              ),
                              child: over
                                  ? DsInlineAlert.negative(
                                      message: tr.lsOnlyLeft(
                                        looseWeightLabel(
                                          _stockLeft!.toStringAsFixed(3),
                                          unitG: tr.lsUnitG,
                                          unitKg: tr.lsUnitKg,
                                        ),
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              _rise(
                120,
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  child: Row(
                    spacing: ds.space.xs,
                    children: [
                      for (final (label, value) in chips)
                        DsChip.common(
                          label,
                          selected: _text == '$value',
                          onTap: () => setState(() => _text = '$value'),
                        ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: ds.space.sm),
              _rise(
                140,
                DsKeypad(onDigit: _digit, onBackspace: _back, rowHeight: rowH),
              ),
              SizedBox(height: ds.space.sm),
              _rise(
                260,
                SizedBox(
                  width: double.infinity,
                  child: DsButton.primary(
                    label: addLabel,
                    onPressed: canAdd
                        ? () {
                            widget.onAdd(sale);
                            widget.onClose();
                          }
                        : null,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    return Row(
      children: [
        DsButton.neutral(
          onPressed: widget.onClose,
          icon: PhosphorIconsBold.x,
          semanticLabel: tr.cancel,
          size: DsButtonSize.md,
        ),
        Expanded(
          child: Column(
            children: [
              DsText.caption1(
                tr.lsPricePerKg(formatPrice(_price)),
                color: ds.color.globalForegroundSecondary,
              ),
              DsText.subheadline(
                widget.product.name ?? tr.product,
                color: ds.color.globalForegroundPrimary,
                weight: 700,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        SizedBox(width: ds.space(44)),
      ],
    );
  }
}

/// The one thing the cashier must do next, shown big on a tinted card.
class _AnswerBox extends StatelessWidget {
  const _AnswerBox({
    required this.label,
    required this.value,
    required this.warning,
  });

  final String label;
  final String value;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final bg = warning
        ? ds.color.systemNegativeBackgroundSecondary
        : ds.color.systemWarningBackgroundSecondary;
    final fg = warning
        ? ds.color.systemNegativeForegroundPrimary
        : ds.color.systemWarningForegroundPrimary;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(ds.radius.xl),
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.symmetric(
          vertical: ds.space.sm,
          horizontal: ds.space.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DsText.subheadline(label, color: fg, align: TextAlign.center),
            Directionality(
              textDirection: TextDirection.ltr,
              child: DsText.largeTitle(
                value,
                color: fg,
                align: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
