import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class DsPressable extends StatefulWidget {
  const DsPressable({
    required this.onPressed,
    required this.child,
    this.excludeFromSemantics = false,
    this.pressesOnPointerDown = false,
    super.key,
  });

  final VoidCallback? onPressed;
  final Widget child;
  // For a surface whose children already expose their own actions.
  final bool excludeFromSemantics;
  // Shows the press and ticks the haptic on raw pointer down, so a key under a draggable
  // parent still reacts at once.
  final bool pressesOnPointerDown;

  @override
  State<DsPressable> createState() => _DsPressableState();
}

class _DsPressableState extends State<DsPressable> {
  static const double _pressedScale = 0.94;
  static const Duration _pressIn = Duration(milliseconds: 110);
  static const Duration _pressOut = Duration(milliseconds: 180);

  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  // Android maps selectionClick to CLOCK_TICK, which many devices (Samsung) never play.
  void _tick() => defaultTargetPlatform == TargetPlatform.android
      ? HapticFeedback.lightImpact()
      : HapticFeedback.selectionClick();

  @override
  void didUpdateWidget(DsPressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onPressed == null) _pressed = false;
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final byPointer = enabled && widget.pressesOnPointerDown;
    final detector = GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: widget.excludeFromSemantics,
      onTapDown: enabled && !byPointer ? (_) => _setPressed(true) : null,
      onTapUp: enabled && !byPointer ? (_) => _setPressed(false) : null,
      onTapCancel: enabled && !byPointer ? () => _setPressed(false) : null,
      onTap: widget.onPressed,
      child: AnimatedScale(
        scale: _pressed ? _pressedScale : 1,
        duration: reduceMotion ? Duration.zero : (_pressed ? _pressIn : _pressOut),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
    if (!byPointer) return detector;
    return Listener(
      onPointerDown: (_) {
        _tick();
        _setPressed(true);
      },
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: detector,
    );
  }
}
