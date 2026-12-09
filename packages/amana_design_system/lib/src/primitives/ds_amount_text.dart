import 'package:flutter/widgets.dart';

import '../theme/ds_context.dart';
import '../theme/ds_motion.dart';

class DsAmountText extends StatelessWidget {
  const DsAmountText(
    this.amount, {
    required this.currency,
    required this.size,
    this.color,
    this.currencySize = 16,
    this.gap = 4,
    this.letterSpacing = -.02,
    this.height = 1.1,
    super.key,
  });

  final String amount;
  final String currency;
  final double size;
  final Color? color;
  final double currencySize;
  final double gap;
  final double letterSpacing;
  final double height;

  static const _fontChange = Duration(milliseconds: 150);

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final fs = ds.space(size);
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          AnimatedDefaultTextStyle(
            duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : _fontChange,
            curve: DsMotion.fade,
            style: ds.text.largeTitle.copyWith(
              fontSize: fs,
              fontWeight: FontWeight.w700,
              height: height,
              letterSpacing: letterSpacing * fs,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: color ?? ds.color.globalForegroundPrimary,
            ),
            child: Text(amount, maxLines: 1, softWrap: false),
          ),
          SizedBox(width: ds.space(gap)),
          Text(
            currency,
            maxLines: 1,
            softWrap: false,
            style: ds.text.headline.copyWith(
              fontSize: ds.space(currencySize),
              fontWeight: FontWeight.w600,
              color: ds.color.globalForegroundTertiary,
            ),
          ),
        ],
      ),
    );
  }
}
