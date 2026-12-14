import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme/ds_context.dart';
import '../theme/ds_motion.dart';
import 'ds_plain_icon.dart';

void _tick() => defaultTargetPlatform == TargetPlatform.android
    ? HapticFeedback.lightImpact()
    : HapticFeedback.selectionClick();

Duration _duration(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 180);

/// Pill toggle: brand track when on, muted when off.
class DsSwitch extends StatelessWidget {
  const DsSwitch({required this.value, required this.onChanged, this.semanticLabel, super.key});

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  static const double _trackWidth = 52;
  static const double _trackHeight = 32;
  static const double _inset = 2;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final enabled = onChanged != null;
    final knob = ds.space(_trackHeight - 2 * _inset);

    return Semantics(
      toggled: value,
      enabled: enabled,
      label: semanticLabel,
      onTap: enabled ? () => onChanged!(!value) : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled
            ? () {
                _tick();
                onChanged!(!value);
              }
            : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.4,
          child: AnimatedContainer(
            duration: _duration(context),
            curve: DsMotion.fade,
            width: ds.space(_trackWidth),
            height: ds.space(_trackHeight),
            padding: EdgeInsets.all(ds.space(_inset)),
            decoration: ShapeDecoration(
              color: value ? ds.brand.brandBackgroundPrimary : ds.color.globalBackgroundMuted,
              shape: StadiumBorder(),
            ),
            child: AnimatedAlign(
              duration: _duration(context),
              curve: DsMotion.fade,
              alignment: value ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
              child: Container(
                width: knob,
                height: knob,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ds.color.globalForegroundOnAccent,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0x33000000),
                      blurRadius: ds.space.xs2,
                      offset: Offset(0, ds.space(1)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Square checkbox with a brand fill and a check glyph.
class DsCheckbox extends StatelessWidget {
  const DsCheckbox({required this.value, required this.onChanged, this.semanticLabel, super.key});

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  static const double _box = 24;
  static const double _target = 44;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final enabled = onChanged != null;
    final edge = ds.space(_box);

    return Semantics(
      checked: value,
      enabled: enabled,
      label: semanticLabel,
      onTap: enabled ? () => onChanged!(!value) : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled
            ? () {
                _tick();
                onChanged!(!value);
              }
            : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.4,
          child: SizedBox(
            width: ds.space(_target),
            height: ds.space(_target),
            child: Center(
              child: AnimatedContainer(
                duration: _duration(context),
                curve: DsMotion.fade,
                width: edge,
                height: edge,
                decoration: ShapeDecoration(
                  color: value ? ds.brand.brandBackgroundPrimary : null,
                  shape: RoundedSuperellipseBorder(
                    borderRadius: BorderRadius.circular(ds.radius.sm),
                    side: value
                        ? BorderSide.none
                        : BorderSide(
                            color: ds.color.globalForegroundDisabled,
                            width: ds.space(1.5),
                          ),
                  ),
                ),
                child: value
                    ? DsPlainIcon(
                        PhosphorIconsBold.check,
                        size: ds.space(16),
                        color: ds.color.globalForegroundOnAccent,
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Round radio; pair several with the same [groupValue].
class DsRadio<T> extends StatelessWidget {
  const DsRadio({
    required this.value,
    required this.groupValue,
    required this.onChanged,
    this.semanticLabel,
    super.key,
  });

  final T value;
  final T? groupValue;
  final ValueChanged<T>? onChanged;
  final String? semanticLabel;

  static const double _ring = 24;
  static const double _dot = 10;
  static const double _target = 44;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final enabled = onChanged != null;
    final selected = value == groupValue;

    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      enabled: enabled,
      label: semanticLabel,
      onTap: enabled ? () => onChanged!(value) : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled
            ? () {
                _tick();
                onChanged!(value);
              }
            : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.4,
          child: SizedBox(
            width: ds.space(_target),
            height: ds.space(_target),
            child: Center(
              child: AnimatedContainer(
                duration: _duration(context),
                curve: DsMotion.fade,
                width: ds.space(_ring),
                height: ds.space(_ring),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? ds.brand.brandBackgroundPrimary : null,
                  border: selected
                      ? null
                      : Border.all(color: ds.color.globalForegroundDisabled, width: ds.space(1.5)),
                ),
                alignment: Alignment.center,
                child: selected
                    ? Container(
                        width: ds.space(_dot),
                        height: ds.space(_dot),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: ds.color.globalForegroundOnAccent,
                        ),
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
