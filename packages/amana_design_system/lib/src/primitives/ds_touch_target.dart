import 'package:flutter/widgets.dart';

/// Gives a smaller control a 48x48 minimum hit area (WCAG 2.2 target size)
/// without changing how it looks: the child stays its own size, centered in
/// the larger tappable box. Wrap the pressable, not the decoration.
///
/// Under tight parent constraints (a fixed-height bar) the box is clamped to
/// what the parent allows rather than overflowing.
class DsTouchTarget extends StatelessWidget {
  const DsTouchTarget({required this.child, super.key});

  final Widget child;

  static const double minSize = 48;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minWidth: minSize, minHeight: minSize),
    child: Center(widthFactor: 1, heightFactor: 1, child: child),
  );
}
