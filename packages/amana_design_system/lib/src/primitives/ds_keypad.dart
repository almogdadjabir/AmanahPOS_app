import 'package:flutter/widgets.dart';
import 'ds_plain_icon.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme/ds_context.dart';
import '../theme/ds_layers.dart';
import '../theme/ds_effects.dart';
import 'ds_pressable.dart';
import 'ds_text.dart';

class DsKeypad extends StatelessWidget {
  const DsKeypad({
    required this.onDigit,
    required this.onBackspace,
    this.action,
    this.onAction,
    this.actionSemanticLabel,
    this.backspaceSemanticLabel,
    this.rowHeight = _rowHeight,
    super.key,
  });

  final ValueChanged<String>? onDigit;
  final VoidCallback? onBackspace;
  final IconData? action;
  final VoidCallback? onAction;
  final String? actionSemanticLabel;
  final String? backspaceSemanticLabel;

  /// Height of one key row. Shrink it when the pad must fit under other content.
  final double rowHeight;

  static const double _maxWidth = 370;
  static const double _rowHeight = 80;
  static const double _iconSize = 32;

  static const List<List<String>> _rows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
  ];

  // Digits and keypads keep their left-to-right order in every locale: a code
  // typed 1-2-3 must read 1-2-3, and the pad matches every phone's pad.
  @override
  Widget build(BuildContext context) =>
      Directionality(textDirection: TextDirection.ltr, child: _buildLtr(context));

  Widget _buildLtr(BuildContext context) {
    final ds = context.ds;
    final colors = ds.color;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: ds.space(_maxWidth)),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: colors.globalBackgroundElevated,
          shadows: DsEffects.shadowDefault(colors.shadowDefault),
          shape: DsShape.adaptive(borderRadius: BorderRadius.circular(ds.radius.xl3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final row in _rows)
              _buildRow(context, [for (final digit in row) _buildDigit(context, digit)]),
            _buildRow(context, [
              _buildAction(context),
              _buildDigit(context, '0'),
              _buildBackspace(context),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(BuildContext context, List<Widget> keys) => SizedBox(
    height: context.ds.space(rowHeight),
    child: Row(children: [for (final key in keys) Expanded(child: key)]),
  );

  Widget _buildKey(
    BuildContext context, {
    required Widget child,
    required VoidCallback? onPressed,
    String? semanticLabel,
  }) {
    return Semantics(
      container: true,
      button: true,
      enabled: onPressed != null,
      label: semanticLabel,
      child: DsPressable(
        pressesOnPointerDown: true,
        onPressed: onPressed,
        child: Center(child: ExcludeSemantics(child: child)),
      ),
    );
  }

  Widget _buildDigit(BuildContext context, String digit) {
    final onDigit = this.onDigit;

    return _buildKey(
      context,
      semanticLabel: digit,
      onPressed: onDigit == null ? null : () => onDigit(digit),
      child: DsText.title2(digit),
    );
  }

  Widget _buildAction(BuildContext context) {
    final icon = action;
    if (icon == null) return const SizedBox.shrink();

    return _buildKey(
      context,
      semanticLabel: actionSemanticLabel,
      onPressed: onAction,
      child: _buildIcon(context, icon),
    );
  }

  Widget _buildBackspace(BuildContext context) => _buildKey(
    context,
    semanticLabel: backspaceSemanticLabel,
    onPressed: onBackspace,
    child: _buildIcon(context, PhosphorIconsFill.backspace),
  );

  Widget _buildIcon(BuildContext context, IconData icon) {
    final ds = context.ds;

    return DsPlainIcon(icon, size: ds.space(_iconSize), color: ds.color.globalForegroundPrimary);
  }
}
