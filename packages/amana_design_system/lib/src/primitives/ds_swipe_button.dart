import 'dart:async';
import 'ds_plain_icon.dart';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../generated/ds_primitives.g.dart';
import '../theme/ds_context.dart';
import '../theme/ds_layers.dart';
import 'ds_glyph_field.dart';
import 'ds_glyph_sprite.dart';
import 'ds_text.dart';

class DsSwipeButton extends StatefulWidget {
  const DsSwipeButton({
    required this.label,
    required this.onCommit,
    this.isLoading = false,
    super.key,
  });

  final String label;
  final VoidCallback? onCommit;
  final bool isLoading;

  static const Key trackKey = ValueKey('swipe-to-send');
  static const Key knobKey = ValueKey('swipe-knob');
  static const Duration cooldown = Duration(seconds: 1);

  @override
  State<DsSwipeButton> createState() => _DsSwipeButtonState();
}

class _DsSwipeButtonState extends State<DsSwipeButton> with SingleTickerProviderStateMixin {
  static const double _height = 60;
  static const double _knob = 56;
  static const double _patternSize = 565;
  static const double _iconSize = 24;
  static const double _threshold = 0.85;
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  Timer? _cooldown;
  bool _committed = false;
  bool _pointerCancelled = false;

  bool get _enabled => widget.onCommit != null && !widget.isLoading;
  bool get _active => _enabled && !_committed;

  @override
  void didUpdateWidget(DsSwipeButton old) {
    super.didUpdateWidget(old);
    if (old.isLoading && !widget.isLoading) _reset();
  }

  @override
  void dispose() {
    _cooldown?.cancel();
    _progress.dispose();
    super.dispose();
  }

  void _reset() {
    _cooldown?.cancel();
    if (!_committed) return;
    _committed = false;
    _progress.animateBack(0, curve: Curves.easeOut);
  }

  void _commit() {
    final onCommit = widget.onCommit;
    if (!_active || onCommit == null) return;
    _committed = true;
    HapticFeedback.mediumImpact();
    onCommit();
    _cooldown = Timer(DsSwipeButton.cooldown, () {
      if (mounted && !widget.isLoading) _reset();
    });
  }

  void _onUpdate(DragUpdateDetails details, double travel, {required bool rtl}) {
    if (!_active || travel <= 0) return;
    final dx = rtl ? -details.delta.dx : details.delta.dx;
    _progress.value = (_progress.value + dx / travel).clamp(0.0, 1.0);
  }

  void _onEnd() {
    if (_committed) return;
    if (_enabled && !_pointerCancelled && _progress.value >= _threshold) {
      _progress.animateTo(1);
      _commit();
    } else {
      _progress.animateBack(0, curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final rtl = Directionality.of(context) == TextDirection.rtl;

    return Semantics(
      key: DsSwipeButton.trackKey,
      container: true,
      button: true,
      enabled: _enabled,
      label: widget.label,
      onTap: _active ? _commit : null,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final travel = constraints.maxWidth - _height;
          final pattern = math.max(ds.space(_patternSize), constraints.maxWidth);

          return Container(
            height: _height,
            clipBehavior: Clip.antiAlias,
            decoration: ShapeDecoration(
              color: _enabled
                  ? ds.brand.brandBackgroundSecondary
                  : ds.color.globalForegroundDisabled,
              shape: StadiumBorder(),
            ),
            child: AnimatedBuilder(
              animation: _progress,
              builder: (context, _) => Stack(
                alignment: AlignmentDirectional.centerStart,
                children: [
                  Positioned.fill(
                    child: Visibility(
                      visible: _enabled,
                      child: Opacity(
                        opacity: 1 - _progress.value,
                        child: DsClip(
                          borderRadius: BorderRadius.circular(ds.radius.full),
                          child: OverflowBox(
                            maxWidth: pattern,
                            maxHeight: pattern,
                            child: SizedBox.square(
                              dimension: pattern,
                              child: DsGlyphField(
                                sprite: const DsGlyphSprite.icon(PhosphorIconsFill.moneyWavy),
                                color: ds.brand.brandForegroundPrimary,
                                opacity: 0.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    left: _height,
                    right: _height,
                    child: Center(
                      child: Opacity(
                        opacity: 1 - _progress.value,
                        child: _enabled
                            ? DsText.headline(
                                widget.label,
                                color: ds.brand.brandForegroundSecondary,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              )
                            : DsText.title3(
                                widget.label,
                                color: ds.color.globalForegroundTertiary,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    start: (_height - _knob) / 2 + _progress.value * travel,
                    child: Listener(
                      onPointerDown: (_) => _pointerCancelled = false,
                      onPointerCancel: (_) => _pointerCancelled = true,
                      child: GestureDetector(
                        key: DsSwipeButton.knobKey,
                        onHorizontalDragUpdate: (details) => _onUpdate(details, travel, rtl: rtl),
                        onHorizontalDragEnd: (_) => _onEnd(),
                        child: Container(
                          width: _knob,
                          height: _knob,
                          foregroundDecoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: ds.color.strokeHcOnlyDefault,
                              width: DsLayers.hairline(context),
                            ),
                          ),
                          decoration: BoxDecoration(
                            color: ds.brand.brandBackgroundPrimary,
                            shape: BoxShape.circle,
                          ),
                          child: DsPlainIcon(
                            rtl
                                ? PhosphorIconsFill.handSwipeLeft
                                : PhosphorIconsFill.handSwipeRight,
                            size: _enabled ? _iconSize : DsSpace.xl3,
                            color: ds.color.globalForegroundOnAccent,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
