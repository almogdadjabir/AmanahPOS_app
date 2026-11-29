import 'package:amana_pos/theme/app_spacing.dart';
import 'package:amana_pos/theme/app_text_styles.dart';
import 'package:amana_pos/theme/app_theme_colors.dart';
import 'package:flutter/material.dart';

/// THE way to show money on screen. Sudanese amounts get very large
/// (12,345,678.00 SDG), so an amount is never ellipsized:
///
///  1. it fits -> one line, "value unit";
///  2. the unit does not fit beside the value -> the unit wraps below it;
///  3. the value alone is wider than the slot -> the whole amount scales
///     down to fit (last resort; the full text is always rendered).
///
/// [singleLine] skips step 2: the amount (value and unit) is one line that
/// scales down to fit. It measures nothing, so it is safe inside
/// `IntrinsicHeight` (the Home hero and stat row).
///
/// Tabular figures, always left-to-right so digits never reorder inside
/// Arabic text. Digit groups never break across lines.
class AppAmount extends StatelessWidget {
  final String value;
  final String? unit;
  final TextStyle style;
  final Color? unitColor;
  final TextAlign textAlign;
  final bool singleLine;

  const AppAmount({
    super.key,
    required this.value,
    required this.style,
    this.unit,
    this.unitColor,
    this.textAlign = TextAlign.end,
    this.singleLine = false,
  });

  @override
  Widget build(BuildContext context) {
    final base = style.tabular;
    final unitStyle = base.copyWith(
      fontSize: (base.fontSize ?? 16) * 0.58,
      fontWeight: FontWeight.w500,
      color: unitColor ?? base.color?.withValues(alpha: 0.6),
      decoration: TextDecoration.none,
    );

    final span = TextSpan(
      children: [
        TextSpan(text: value, style: base),
        if (unit != null) ...[
          const TextSpan(text: ' '),
          TextSpan(text: unit, style: unitStyle),
        ],
      ],
    );

    final scaled = Align(
      alignment: switch (textAlign) {
        TextAlign.start || TextAlign.left => Alignment.centerLeft,
        TextAlign.center => Alignment.center,
        _ => Alignment.centerRight,
      },
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text.rich(span, softWrap: false, maxLines: 1),
      ),
    );

    return Directionality(
      textDirection: TextDirection.ltr,
      child: singleLine
          ? scaled
          : LayoutBuilder(
              builder: (context, box) {
                final valueWidth = _valueWidth(
                  base,
                  MediaQuery.textScalerOf(context),
                );
                final tooWide =
                    box.hasBoundedWidth && valueWidth > box.maxWidth;
                return tooWide ? scaled : Text.rich(span, textAlign: textAlign);
              },
            ),
    );
  }

  double _valueWidth(TextStyle base, TextScaler scale) {
    final p = TextPainter(
      text: TextSpan(text: value, style: base),
      textDirection: TextDirection.ltr,
      textScaler: scale,
      maxLines: 1,
    )..layout();
    final w = p.width;
    p.dispose();
    return w;
  }
}

/// A label with an amount beside it. The amount keeps its natural width (up
/// to [maxAmountFraction] of the row); the label takes the rest and WRAPS
/// rather than truncating, so neither side is ever cut off.
class AppAmountRow extends StatelessWidget {
  final String label;
  final String value;
  final String? unit;
  final TextStyle? labelStyle;
  final TextStyle amountStyle;
  final double maxAmountFraction;

  const AppAmountRow({
    super.key,
    required this.label,
    required this.value,
    required this.amountStyle,
    this.unit,
    this.labelStyle,
    this.maxAmountFraction = 0.7,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedLabel =
        labelStyle ??
        Theme.of(context).textTheme.bodyMedium!.copyWith(
          color: context.appColors.textSecondary,
        );

    return LayoutBuilder(
      builder: (context, box) {
        final cap = box.hasBoundedWidth
            ? box.maxWidth * maxAmountFraction
            : double.infinity;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: Text(label, style: resolvedLabel)),
            const SizedBox(width: AppDims.s3),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: cap),
              child: AppAmount(value: value, unit: unit, style: amountStyle),
            ),
          ],
        );
      },
    );
  }
}
