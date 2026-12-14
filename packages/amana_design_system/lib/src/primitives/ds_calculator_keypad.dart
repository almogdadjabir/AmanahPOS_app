import 'package:flutter/widgets.dart';
import 'ds_plain_icon.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme/ds_context.dart';
import '../theme/ds_layers.dart';
import '../theme/ds_motion.dart';
import 'ds_pressable.dart';
import 'ds_rise.dart';

class DsCalculatorKeypad extends StatelessWidget {
  const DsCalculatorKeypad({
    required this.onKey,
    this.onClear,
    this.activeOperator,
    this.keyHeight = 56,
    this.revealed = true,
    this.backspaceSemanticLabel,
    super.key,
  });

  final ValueChanged<String> onKey;
  final VoidCallback? onClear;
  final String? activeOperator;
  final double keyHeight;
  final bool revealed;
  final String? backspaceSemanticLabel;

  static const backspace = '⌫';
  static const keys = [
    '1',
    '2',
    '3',
    '÷',
    '4',
    '5',
    '6',
    '×',
    '7',
    '8',
    '9',
    '−',
    '000',
    '0',
    backspace,
    '+',
  ];
  static const operators = {'+', '−', '×', '÷'};

  static Duration revealDelay(int row, int col) =>
      Duration(milliseconds: 140 + (3 - row) * 28 + col * 14);

  // Digits and keypads keep their left-to-right order in every locale: a code
  // typed 1-2-3 must read 1-2-3, and the pad matches every phone's pad.
  @override
  Widget build(BuildContext context) =>
      Directionality(textDirection: TextDirection.ltr, child: _buildLtr(context));

  Widget _buildLtr(BuildContext context) {
    final ds = context.ds;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: ds.space.xs,
      children: [
        for (var r = 0; r < 4; r++)
          Row(
            spacing: ds.space.xs,
            children: [
              for (var c = 0; c < 4; c++)
                if (c < 3)
                  Expanded(child: _key(context, r, c))
                else
                  SizedBox(width: ds.space(72), child: _key(context, r, c)),
            ],
          ),
      ],
    );
  }

  Widget _key(BuildContext context, int row, int col) {
    final ds = context.ds;
    final k = keys[row * 4 + col];
    final op = operators.contains(k);
    final active = op && activeOperator == k;
    final back = k == backspace;
    final bg = active
        ? ds.brand.brandBackgroundPrimary
        : op
        ? ds.brand.brandBackgroundSecondary
        : back
        ? ds.color.globalBackgroundMuted
        : ds.color.globalBackgroundElevated;
    final ink = active
        ? ds.color.globalForegroundOnAccent
        : op
        ? ds.brand.brandForegroundSecondary
        : ds.color.globalForegroundPrimary;
    return DsRise(
      revealed: revealed,
      delay: revealDelay(row, col),
      dy: 36,
      scale: .92,
      curve: DsMotion.springOvershoot,
      reverseCurve: DsMotion.fade,
      reverseDuration: const Duration(milliseconds: 300),
      reverseFadeDuration: const Duration(milliseconds: 120),
      child: Semantics(
        key: ValueKey('ds-calc-key-$k'),
        container: true,
        button: true,
        label: back ? backspaceSemanticLabel : k,
        excludeSemantics: true,
        onTap: () => onKey(k),
        child: GestureDetector(
          onLongPress: back ? onClear : null,
          child: DsPressable(
            onPressed: () => onKey(k),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              height: ds.space(keyHeight),
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: bg,
                shape: DsShape.adaptive(borderRadius: BorderRadius.circular(ds.radius.lg)),
              ),
              child: back
                  ? DsPlainIcon(PhosphorIconsRegular.backspace, size: ds.space(24), color: ink)
                  : Text(
                      k,
                      style: ds.text.title2.copyWith(
                        color: ink,
                        fontSize: ds.space(
                          k == '000'
                              ? 20
                              : op
                              ? 26
                              : 25,
                        ),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
