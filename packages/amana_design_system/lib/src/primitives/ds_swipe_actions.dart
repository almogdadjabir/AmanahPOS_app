import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../theme/ds_context.dart';
import '../theme/ds_motion.dart';
import 'ds_icon.dart';
import 'ds_text.dart';

enum DsSwipeTone { brand, info, positive, warning, negative, neutral }

class DsSwipeAction {
  const DsSwipeAction({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.tone = DsSwipeTone.brand,
    this.mirrorInRtl = false,
  });

  /// Direction-bearing glyph (undo / return arrow): flipped in RTL.
  final bool mirrorInRtl;

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final DsSwipeTone tone;
}

/// Swipe-to-reveal row actions (iOS style). Drag toward the start side to
/// reveal up to two actions at the end edge; a release snaps open or closed.
/// Mirrors in RTL. While open a tap on the row closes it. Screen readers get
/// the actions as custom semantics actions.
class DsSwipeActions extends StatefulWidget {
  const DsSwipeActions({required this.child, required this.actions, super.key});

  final Widget child;
  final List<DsSwipeAction> actions;

  @override
  State<DsSwipeActions> createState() => _DsSwipeActionsState();
}

class _DsSwipeActionsState extends State<DsSwipeActions> with SingleTickerProviderStateMixin {
  static const double _actionWidth = 84;
  static const double _flingVelocity = 400;
  static const Duration _settleDuration = Duration(milliseconds: 280);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _settleDuration,
  );

  double _full(BuildContext context) => context.ds.space(_actionWidth) * widget.actions.length;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _drag(DragUpdateDetails details, bool isRtl, double full) {
    final delta = (isRtl ? details.delta.dx : -details.delta.dx) / full;
    final before = _controller.value;
    _controller.value = (_controller.value + delta).clamp(0.0, 1.0);
    if (before < 0.5 && _controller.value >= 0.5) HapticFeedback.selectionClick();
  }

  void _end(DragEndDetails details, bool isRtl) {
    final velocity = isRtl
        ? details.velocity.pixelsPerSecond.dx
        : -details.velocity.pixelsPerSecond.dx;
    final open = velocity.abs() > _flingVelocity ? velocity > 0 : _controller.value > 0.5;
    _settle(open);
  }

  void _settle(bool open) {
    final target = open ? 1.0 : 0.0;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = target;
      return;
    }
    _controller.animateTo(target, curve: DsMotion.sheet);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final full = _full(context);

    return Semantics(
      customSemanticsActions: {
        for (final action in widget.actions)
          CustomSemanticsAction(label: action.label): action.onPressed,
      },
      child: ClipRect(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragUpdate: (d) => _drag(d, isRtl, full),
          onHorizontalDragEnd: (d) => _end(d, isRtl),
          child: Stack(
            children: [
              Positioned.fill(
                // Painted only once the row moves: at rest the actions would
                // bleed a hairline of colour around the row's edges.
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (_, child) => Visibility(
                    visible: _controller.value > 0,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: child!,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: SizedBox(
                      width: full,
                      child: Row(
                        children: [
                          for (final action in widget.actions)
                            SizedBox(
                              width: ds.space(_actionWidth),
                              child: _ActionButton(
                                action: action,
                                onPressed: () {
                                  _settle(false);
                                  action.onPressed();
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              AnimatedBuilder(
                animation: _controller,
                builder: (context, child) => Transform.translate(
                  offset: Offset(_controller.value * full * (isRtl ? 1 : -1), 0),
                  child: child,
                ),
                child: _CloseOnTap(
                  controller: _controller,
                  onClose: () => _settle(false),
                  child: widget.child,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// While the row is open, a tap anywhere on it closes it instead of activating it.
class _CloseOnTap extends StatelessWidget {
  const _CloseOnTap({required this.controller, required this.onClose, required this.child});

  final AnimationController controller;
  final VoidCallback onClose;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      if (controller.value <= 0.02) return child;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onClose,
        child: AbsorbPointer(child: child),
      );
    },
  );
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.action, required this.onPressed});

  final DsSwipeAction action;
  final VoidCallback onPressed;

  Color _fill(BuildContext context) {
    final ds = context.ds;
    return switch (action.tone) {
      DsSwipeTone.brand => ds.brand.brandBackgroundPrimary,
      DsSwipeTone.info => ds.color.systemInfoBackgroundPrimary,
      DsSwipeTone.positive => ds.color.systemPositiveBackgroundPrimary,
      DsSwipeTone.warning => ds.color.systemWarningBackgroundPrimary,
      DsSwipeTone.negative => ds.color.systemNegativeBackgroundPrimary,
      DsSwipeTone.neutral => ds.color.globalBackgroundInverseElevated,
    };
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final ink = ds.color.globalForegroundOnAccent;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onPressed,
      child: ColoredBox(
        color: _fill(context),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            DsIcon(action.icon, size: 22, color: ink, mirrorInRtl: action.mirrorInRtl),
            SizedBox(height: ds.space(2)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: ds.space.xs2),
              child: DsText.footnote(
                action.label,
                color: ink,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                align: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
