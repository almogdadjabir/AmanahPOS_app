import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/widgets/page_kit.dart';
import 'package:amana_pos/core/fx/fx_currency_words.dart';
import 'package:amana_pos/core/fx/fx_local.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' show DateFormat;

import 'fx_format.dart';
import 'fx_leave_out_screen.dart';
import 'fx_prompt_cubit.dart';

/// Opens the daily rate sheet over whatever is on screen.
Future<void> showFxRateSheet(
  BuildContext context,
  FxPromptCubit cubit, {
  FxPickerSource? picker,
}) => showDsSheet<void>(
  context,
  builder: (_) => BlocProvider.value(
    value: cubit,
    child: FxRateSheet(picker: picker),
  ),
);

/// "Today's dollar rate": the typed rate, what it changes, Apply / Not now.
class FxRateSheet extends StatefulWidget {
  const FxRateSheet({super.key, this.picker});

  final FxPickerSource? picker;

  @override
  State<FxRateSheet> createState() => _FxRateSheetState();
}

class _FxRateSheetState extends State<FxRateSheet> {
  late final TextEditingController _controller;
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: context.read<FxPromptCubit>().state.rateText,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    final cubit = context.read<FxPromptCubit>();
    final nav = Navigator.of(context);
    final n = await cubit.apply();
    if (n == null) return;
    nav.pop();
    GlobalSnackBar.showSuccess(message: nav.context.tr.fxApplied('$n'));
  }

  Future<void> _notNow() async {
    final nav = Navigator.of(context);
    final cubit = context.read<FxPromptCubit>();
    // Opened from Settings: just close, never hide today's daily prompt.
    if (!cubit.state.manual) await cubit.notNow();
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final safe = MediaQuery.viewPaddingOf(context).bottom;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';

    return BlocBuilder<FxPromptCubit, FxPromptState>(
      builder: (context, s) {
        final words = FxCurrencyWords.of(
          code: s.currency,
          nameEn: s.currencyNameEn,
          nameAr: s.currencyNameAr,
          arabic: arabic,
        );
        return Align(
          alignment: Alignment.bottomCenter,
          heightFactor: 1,
          child: Container(
            padding: EdgeInsets.fromLTRB(
              ds.space(16),
              ds.space(10),
              ds.space(16),
              (safe > ds.space(30) ? safe : ds.space(30)) + keyboard,
            ),
            decoration: ShapeDecoration(
              color: ds.color.globalBackgroundBase,
              shape: DsShape.adaptive(
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(ds.space(34)),
                ),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: ds.space(36),
                    height: ds.space(5),
                    margin: EdgeInsets.only(bottom: ds.space(10)),
                    decoration: ShapeDecoration(
                      color: ds.color.globalForegroundDisabled,
                      shape: DsShape.adaptive(
                        borderRadius: BorderRadius.circular(ds.space(3)),
                      ),
                    ),
                  ),
                ),
                Semantics(
                  header: true,
                  child: KitText(
                    tr.fxPromptTitle(words.short),
                    size: 22,
                    weight: 700,
                    align: TextAlign.center,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(
                    top: ds.space(2),
                    bottom: ds.space(12),
                  ),
                  child: KitText(
                    _sub(context, s),
                    size: 15,
                    align: TextAlign.center,
                    color: ds.color.globalForegroundSecondary,
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _RateBox(
                          controller: _controller,
                          focus: _focus,
                          state: s,
                          words: words,
                        ),
                        if (!s.invalid && s.preview != null)
                          _Preview(state: s, picker: widget.picker),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: ds.space(8)),
                _SheetButton(
                  label: tr.fxApply,
                  onPressed: s.canApply ? _apply : null,
                ),
                SizedBox(height: ds.space(4)),
                DsPressable(
                  onPressed: s.applying ? null : _notNow,
                  child: Container(
                    padding: EdgeInsets.all(ds.space(14)),
                    alignment: Alignment.center,
                    child: KitText(
                      s.manual ? tr.cancel : tr.fxNotNow,
                      size: 16,
                      weight: 600,
                      color: ds.brand.brandForegroundPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _sub(BuildContext context, FxPromptState s) {
    final tr = context.tr;
    final last = s.lastRate;
    if (last == null) return tr.fxLastNone;
    final rate = FxFormat.money(last);
    if (s.lastConfirmedYesterday) return tr.fxLastYesterday(rate);
    final at = s.lastConfirmedAt;
    if (at == null) return tr.fxLastNone;
    final locale = Localizations.localeOf(context).toString();
    return tr.fxLastOn(DateFormat('d MMM', locale).format(at.toLocal()), rate);
  }
}

class _SheetButton extends StatelessWidget {
  const _SheetButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final on = onPressed != null;
    return Semantics(
      button: true,
      enabled: on,
      child: DsPressable(
        onPressed: onPressed,
        child: Container(
          padding: EdgeInsets.all(ds.space(14)),
          alignment: Alignment.center,
          decoration: ShapeDecoration(
            color: on
                ? ds.brand.brandBackgroundPrimary
                : ds.color.globalBackgroundMuted,
            shape: StadiumBorder(),
          ),
          child: KitText(
            label,
            size: 16,
            weight: 600,
            color: on
                ? ds.color.globalForegroundOnAccent
                : ds.color.globalForegroundDisabled,
          ),
        ),
      ),
    );
  }
}

class _RateBox extends StatelessWidget {
  const _RateBox({
    required this.controller,
    required this.focus,
    required this.state,
    required this.words,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final FxPromptState state;
  final FxCurrencyWords words;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final s = state;
    final unit = s.localCurrency == null || s.localCurrency == 'SDG'
        ? tr.shUnit
        : s.localCurrency!;
    final big = s.invalid || controller.text.length > 10;
    final numberStyle = KitText.style(
      context,
      size: big ? 30 : 44,
      weight: 700,
    ).copyWith(letterSpacing: big ? -0.6 : -0.88);

    return Container(
      margin: EdgeInsets.only(bottom: ds.space(10)),
      padding: EdgeInsets.symmetric(
        vertical: ds.space(18),
        horizontal: ds.space(16),
      ),
      decoration: ShapeDecoration(
        color: DsSheetScope.of(context)
            ? ds.layers.elevatedFill
            : ds.color.globalBackgroundElevated,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(ds.space(24)),
          side: s.invalid
              ? BorderSide(
                  color: ds.color.systemNegativeBackgroundPrimary,
                  width: 2,
                )
              : BorderSide.none,
        ),
      ),
      child: Column(
        children: [
          KitText(
            tr.fxPer(words.long),
            size: 14,
            color: ds.color.globalForegroundSecondary,
          ),
          Padding(
            padding: EdgeInsets.symmetric(vertical: ds.space(2)),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minWidth: ds.space(24)),
                      child: IntrinsicWidth(
                        child: EditableText(
                          controller: controller,
                          focusNode: focus,
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.ltr,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: const [FxRateFormatter()],
                          cursorColor: ds.brand.brandBackgroundPrimary,
                          backgroundCursorColor: ds.color.globalBackgroundMuted,
                          style: numberStyle,
                          onChanged: context.read<FxPromptCubit>().onRateText,
                          onTapOutside: (_) => focus.unfocus(),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: ds.space(6)),
                  KitText(
                    unit,
                    size: 20,
                    weight: 500,
                    color: ds.color.globalForegroundDisabled,
                  ),
                ],
              ),
            ),
          ),
          if (s.invalid)
            Padding(
              padding: EdgeInsets.only(top: ds.space(6)),
              child: KitText(
                tr.fxRateTooHigh,
                size: 14,
                align: TextAlign.center,
                color: ds.color.systemNegativeBackgroundPrimary,
              ),
            )
          else
            _ChangeChip(state: s),
        ],
      ),
    );
  }
}

class _ChangeChip extends StatelessWidget {
  const _ChangeChip({required this.state});

  final FxPromptState state;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final f = state.changeFraction;
    final rate = state.rate;
    final last = state.lastRate;
    if (f == null || rate == null || last == null) {
      return const SizedBox.shrink();
    }
    final pct = FxFormat.pct(last, rate);
    if (pct == '0.0') {
      return KitText(
        tr.fxChangeSame,
        size: 14,
        color: ds.color.globalForegroundSecondary,
      );
    }
    final up = f > Decimal.zero;
    final y = state.lastConfirmedYesterday;
    final label = up
        ? (y ? tr.fxChangeUpYesterday(pct) : tr.fxChangeUpLast(pct))
        : (y ? tr.fxChangeDownYesterday(pct) : tr.fxChangeDownLast(pct));
    final fill = up
        ? ds.color.systemWarningBackgroundSecondary
        : ds.color.systemPositiveBackgroundSecondary;
    final ink = up
        ? ds.color.systemWarningForegroundSecondary
        : ds.color.systemPositiveForegroundSecondary;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: ds.space(10),
        vertical: ds.space(4),
      ),
      decoration: ShapeDecoration(color: fill, shape: StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: ds.space(4),
        children: [
          DsIcon(
            up ? PhosphorIconsBold.trendUp : PhosphorIconsBold.trendDown,
            size: ds.space(14),
            color: ink,
          ),
          Flexible(child: KitText(label, size: 14, weight: 600, color: ink)),
        ],
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.state, required this.picker});

  final FxPromptState state;
  final FxPickerSource? picker;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final p = state.preview!;
    final dp = state.localCurrency == null || state.localCurrency == 'SDG'
        ? tr.shUnit
        : state.localCurrency!;
    final hasStock =
        p.stockValueBefore != Decimal.zero || p.stockValueAfter != Decimal.zero;
    final delta = p.stockDelta;
    final sign = delta > Decimal.zero ? '+' : (delta < Decimal.zero ? '-' : '');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            ds.space(16),
            ds.space(6),
            ds.space(16),
            ds.space(2),
          ),
          child: KitText(
            tr.fxWhatChanges.toUpperCase(),
            size: 12,
            color: ds.color.globalForegroundSecondary,
          ),
        ),
        _PlainCard(
          children: [
            _Kv(label: tr.fxProductsNewPrice, value: '${p.count}'),
            for (final m in p.topMovers()) _Mover(change: m),
            if (hasStock)
              _Kv(
                label: tr.fxStockValue(dp),
                value: '$sign${FxFormat.money(delta.abs())}',
                ltr: true,
              ),
          ],
        ),
        SizedBox(height: ds.space(10)),
        KitCard(
          children: [
            KitRow(
              title: tr.fxLeaveOut,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: ds.space(8),
                children: [
                  KitText(
                    state.leftOut == 0
                        ? tr.fxNone
                        : tr.fxLeftOut('${state.leftOut}'),
                    size: 16,
                    color: ds.color.globalForegroundSecondary,
                  ),
                  const KitCaret(),
                ],
              ),
              onTap: () => openFxLeaveOut(
                context,
                context.read<FxPromptCubit>(),
                picker: picker,
              ),
            ),
          ],
        ),
        SizedBox(height: ds.space(10)),
      ],
    );
  }
}

/// A white card of rows without hairlines (the sample's "What changes").
class _PlainCard extends StatelessWidget {
  const _PlainCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: kitCardDecoration(context),
    child: DsClip(
      borderRadius: BorderRadius.circular(context.ds.space(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}

class _Kv extends StatelessWidget {
  const _Kv({required this.label, required this.value, this.ltr = false});

  final String label;
  final String value;
  final bool ltr;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: ds.space(16),
        vertical: ds.space(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: KitText(
              label,
              size: 15,
              color: ds.color.globalForegroundSecondary,
            ),
          ),
          SizedBox(width: ds.space(8)),
          Directionality(
            textDirection: ltr ? TextDirection.ltr : Directionality.of(context),
            child: KitText(value, size: 15, weight: 600),
          ),
        ],
      ),
    );
  }
}

class _Mover extends StatelessWidget {
  const _Mover({required this.change});

  final FxChange change;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final old = change.oldPrice;
    final oldStyle = KitText.style(
      context,
      size: 14,
      color: ds.color.globalForegroundTertiary,
    ).copyWith(decoration: TextDecoration.lineThrough);
    final newStyle = KitText.style(context, size: 14, weight: 600);

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: ds.space(16),
        vertical: ds.space(10),
      ),
      child: Row(
        spacing: ds.space(8),
        children: [
          Expanded(
            child: KitText(change.name, size: 15, weight: 500, maxLines: 1),
          ),
          Directionality(
            textDirection: TextDirection.ltr,
            child: RichText(
              text: TextSpan(
                children: [
                  if (old != null)
                    TextSpan(text: FxFormat.money(old), style: oldStyle),
                  if (old != null) TextSpan(text: ' → ', style: newStyle),
                  TextSpan(
                    text: FxFormat.money(change.newPrice),
                    style: newStyle,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
