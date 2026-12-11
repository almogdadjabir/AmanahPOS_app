import 'package:flutter/widgets.dart';

import '../theme/ds_context.dart';
import 'ds_text.dart';

/// A signed or compound figure ("−250", "+1,200") kept in its own order inside
/// right-to-left text, so the sign stays in front of the digits. Plain numbers
/// and left-to-right text are returned unchanged.
String dsFigure(BuildContext context, String figure) =>
    Directionality.of(context) != TextDirection.rtl || _plainNumber.hasMatch(figure)
    ? figure
    : '\u2066$figure\u2069';

final RegExp _plainNumber = RegExp(r'^[0-9.,]*$');

enum DsAmountSize { largeTitle, title1, title2, title3, headline, body, subheadline, footnote }

enum DsAmountAlign { start, center, end }

/// THE way to show money. Amounts get very large (12,345,678.00 SDG), so one is
/// never ellipsized:
///
///  1. it fits: one line, "value unit";
///  2. the unit does not fit beside the value: the unit wraps below it;
///  3. the value alone is wider than the slot: the whole amount scales down.
///
/// [singleLine] skips step 2 and never measures, so it is safe inside
/// `IntrinsicHeight`. The unit follows the number in the reading direction, so
/// it sits to its left in Arabic; the figure itself never reorders. [align]
/// follows the ambient direction (`start` is the right edge in RTL).
class DsAmount extends StatelessWidget {
  const DsAmount({
    required this.value,
    this.unit,
    this.size = DsAmountSize.title2,
    this.color,
    this.unitColor,
    this.align = DsAmountAlign.end,
    this.singleLine = false,
    super.key,
  });

  final String value;
  final String? unit;
  final DsAmountSize size;
  final Color? color;
  final Color? unitColor;
  final DsAmountAlign align;
  final bool singleLine;

  static const double _unitRatio = 0.58;

  TextStyle _base(BuildContext context) {
    final ds = context.ds;
    final style = switch (size) {
      DsAmountSize.largeTitle => ds.text.largeTitle,
      DsAmountSize.title1 => ds.text.title1,
      DsAmountSize.title2 => ds.text.title2,
      DsAmountSize.title3 => ds.text.title3,
      DsAmountSize.headline => ds.text.headline,
      DsAmountSize.body => ds.text.body,
      DsAmountSize.subheadline => ds.text.subheadline,
      DsAmountSize.footnote => ds.text.footnote,
    };
    return style.copyWith(
      color: color ?? ds.color.globalForegroundPrimary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final base = _base(context);
    final unitStyle = base.copyWith(
      fontSize: (base.fontSize ?? 16) * _unitRatio,
      fontWeight: FontWeight.w500,
      color: unitColor ?? ds.color.globalForegroundSecondary,
    );
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final atRight = switch (align) {
      DsAmountAlign.start => isRtl,
      DsAmountAlign.end => !isRtl,
      DsAmountAlign.center => false,
    };
    final alignment = align == DsAmountAlign.center
        ? Alignment.center
        : (atRight ? Alignment.centerRight : Alignment.centerLeft);
    final textAlign = align == DsAmountAlign.center
        ? TextAlign.center
        : (atRight ? TextAlign.right : TextAlign.left);

    final span = TextSpan(
      children: [
        TextSpan(text: dsFigure(context, value), style: base),
        if (unit != null) ...[const TextSpan(text: ' '), TextSpan(text: unit, style: unitStyle)],
      ],
    );

    final scaled = Align(
      alignment: alignment,
      child: FittedBox(fit: BoxFit.scaleDown, child: Text.rich(span, softWrap: false, maxLines: 1)),
    );

    return Semantics(
      label: unit == null ? value : '$value $unit',
      excludeSemantics: true,
      child: singleLine
          ? scaled
          : LayoutBuilder(
              builder: (context, box) {
                final tooWide =
                    box.hasBoundedWidth &&
                    _valueWidth(base, MediaQuery.textScalerOf(context)) > box.maxWidth;
                return tooWide ? scaled : Text.rich(span, textAlign: textAlign);
              },
            ),
    );
  }

  double _valueWidth(TextStyle base, TextScaler scale) {
    final painter = TextPainter(
      text: TextSpan(text: value, style: base),
      textDirection: TextDirection.ltr,
      textScaler: scale,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }
}

/// A label beside an amount. The amount keeps its natural width (up to
/// [maxAmountFraction] of the row); the label takes the rest and wraps.
class DsAmountRow extends StatelessWidget {
  const DsAmountRow({
    required this.label,
    required this.value,
    this.unit,
    this.size = DsAmountSize.body,
    this.color,
    this.maxAmountFraction = 0.7,
    super.key,
  });

  final String label;
  final String value;
  final String? unit;
  final DsAmountSize size;
  final Color? color;
  final double maxAmountFraction;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return LayoutBuilder(
      builder: (context, box) {
        final cap = box.hasBoundedWidth ? box.maxWidth * maxAmountFraction : double.infinity;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: DsText.body(label, color: ds.color.globalForegroundSecondary)),
            SizedBox(width: ds.space.sm),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: cap),
              child: DsAmount(value: value, unit: unit, size: size, color: color),
            ),
          ],
        );
      },
    );
  }
}
