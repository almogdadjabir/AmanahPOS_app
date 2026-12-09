import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/ds_context.dart';
import '../theme/ds_strings.dart';
import 'ds_dot_loader.dart';
import 'ds_field_frame.dart';
import 'ds_text.dart';

class DsPinField extends StatefulWidget {
  const DsPinField({
    required this.value,
    this.length = 4,
    this.isLoading = false,
    this.isSuccess = false,
    this.errorText,
    this.onErrorSettled,
    this.semanticLabel,
    super.key,
  });

  final String value;
  final int length;
  final bool isLoading;
  final bool isSuccess;
  final String? errorText;
  final VoidCallback? onErrorSettled;
  final String? semanticLabel;

  static const Duration errorHold = Duration(milliseconds: 1100);
  static const double _slotWidth = 38;
  static const String _slot = '•';
  static const double _contentHeight = 38;
  static const double _shakeExtent = 9;
  static const Duration _shakeDuration = Duration(milliseconds: 500);
  static const Duration _swap = Duration(milliseconds: 200);

  @override
  State<DsPinField> createState() => _DsPinFieldState();
}

class _DsPinFieldState extends State<DsPinField> with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: DsPinField._shakeDuration,
  );

  Timer? _hold;

  @override
  void initState() {
    super.initState();
    if (widget.errorText != null) _onRejected();
  }

  @override
  void didUpdateWidget(DsPinField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.errorText == oldWidget.errorText) return;

    _hold?.cancel();
    if (widget.errorText != null) _onRejected();
  }

  void _onRejected() {
    _hold = Timer(DsPinField.errorHold, () {
      if (mounted) widget.onErrorSettled?.call();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !MediaQuery.disableAnimationsOf(context)) _shake.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _hold?.cancel();
    _shake.dispose();
    super.dispose();
  }

  double get _offset {
    final t = _shake.value;
    if (t == 0 || t == 1) return 0;
    return math.sin(t * math.pi * 3) * DsPinField._shakeExtent * (1 - t);
  }

  // Digits and keypads keep their left-to-right order in every locale: a code
  // typed 1-2-3 must read 1-2-3, and the pad matches every phone's pad.
  @override
  Widget build(BuildContext context) =>
      Directionality(textDirection: TextDirection.ltr, child: _buildLtr(context));

  Widget _buildLtr(BuildContext context) {
    final ds = context.ds;

    final contentWidth =
        ds.space(DsPinField._slotWidth) * widget.length + ds.space.xs * (widget.length - 1);

    final strings = DsStringsScope.of(context);
    final progress = DsStrings.fill(strings.digitsEntered, [widget.value.length, widget.length]);

    return Semantics(
      container: true,
      liveRegion: true,
      label: '${widget.semanticLabel ?? strings.pinCode}, $progress',
      child: AnimatedBuilder(
        animation: _shake,
        builder: (context, child) => Transform.translate(offset: Offset(_offset, 0), child: child),
        child: IntrinsicWidth(
          child: DsFieldFrame(
            isElevated: true,
            isFocused: false,
            errorText: widget.errorText,
            padding: EdgeInsets.symmetric(horizontal: ds.space.xl, vertical: ds.space.md),
            child: SizedBox(
              width: contentWidth,
              child: AnimatedSwitcher(
                duration: DsPinField._swap,
                child: widget.isLoading
                    ? const Center(
                        key: ValueKey('checking'),
                        child: DsDotLoader(size: DsPinField._contentHeight),
                      )
                    : ExcludeSemantics(child: _buildSlots(context)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSlots(BuildContext context) {
    final ds = context.ds;
    final colors = ds.color;
    final filled = switch ((widget.errorText, widget.isSuccess)) {
      (final String _, _) => colors.systemNegativeForegroundSecondary,
      (null, true) => colors.systemPositiveForegroundPrimary,
      (null, false) => colors.globalForegroundPrimary,
    };

    return Row(
      key: const ValueKey('slots'),
      mainAxisSize: MainAxisSize.min,
      spacing: ds.space.xs,
      children: [
        for (var index = 0; index < widget.length; index++)
          SizedBox(
            width: ds.space(DsPinField._slotWidth),
            child: DsText.largeTitle(
              DsPinField._slot,
              align: TextAlign.center,
              color: index < widget.value.length ? filled : colors.globalForegroundDisabled,
            ),
          ),
      ],
    );
  }
}
