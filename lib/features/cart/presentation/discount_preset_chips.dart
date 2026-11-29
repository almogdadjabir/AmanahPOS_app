import 'package:amana_pos/features/pos/domain/discount_presets.dart';
import 'package:amana_pos/theme/app_spacing.dart';
import 'package:amana_pos/widgets/app_filter_chip.dart';
import 'package:flutter/material.dart';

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
  Widget build(BuildContext context) => Wrap(
    spacing: AppDims.s2,
    runSpacing: AppDims.s2,
    children: [
      for (final p in percentPresets(maxPercent: maxPercent))
        AppFilterChip(
          label: '$p%',
          selected: presetMatches(typed, p),
          onTap: () => onPick(p),
        ),
    ],
  );
}
