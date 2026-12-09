import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/features/pos/domain/discount_presets.dart';
import 'package:flutter/widgets.dart';

/// Quick percent suggestions for a discount input. The chip equal to [typed]
/// shows selected; typing anything else deselects it. Wraps on narrow widths.
class DiscountPresetChips extends StatelessWidget {
  const DiscountPresetChips({
    super.key,
    required this.typed,
    required this.onPick,
    this.maxPercent = 100,
  });

  final String typed;
  final ValueChanged<int> onPick;
  final int maxPercent;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Wrap(
      spacing: ds.space.xs,
      runSpacing: ds.space.xs,
      children: [
        for (final p in percentPresets(maxPercent: maxPercent))
          DsChip.common(
            '$p%',
            selected: presetMatches(typed, p),
            onTap: () => onPick(p),
          ),
      ],
    );
  }
}
