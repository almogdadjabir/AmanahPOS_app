import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/features/cart/presentation/qty_button.dart';
import 'package:flutter/widgets.dart';

class QtyStepper extends StatelessWidget {
  const QtyStepper({
    super.key,
    required this.qty,
    required this.onMinus,
    required this.onPlus,
  });

  final int qty;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: ds.color.globalBackgroundMuted,
        borderRadius: BorderRadius.circular(ds.radius.full),
      ),
      child: SizedBox(
        height: ds.space(32),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            QtyButton(icon: PhosphorIconsRegular.minus, onTap: onMinus),
            SizedBox(
              width: ds.space(22),
              child: DsText.headline('$qty', align: TextAlign.center),
            ),
            QtyButton(icon: PhosphorIconsRegular.plus, onTap: onPlus),
          ],
        ),
      ),
    );
  }
}
