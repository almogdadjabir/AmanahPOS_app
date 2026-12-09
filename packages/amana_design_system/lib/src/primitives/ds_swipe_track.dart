import 'package:flutter/gestures.dart';
import 'ds_plain_icon.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme/ds_context.dart';
import '../theme/ds_motion.dart';
import 'ds_spinner.dart';
import 'ds_text.dart';

// waiting: a re-quote is in flight; looks live, holds the knob until ready.
enum DsSwipeTrackState { disabled, waiting, ready, sending, done }

class DsSwipeTrack extends StatefulWidget {
  const DsSwipeTrack({
    required this.label,
    required this.state,
    required this.onCommit,
    this.armedLabel = 'Release to send',
    this.sendingLabel = 'Sending…',
    this.waitingLabel = 'Calculating…',
    this.isError = false,
    super.key,
  });

  final String label, armedLabel, sendingLabel, waitingLabel;
  final DsSwipeTrackState state;
  final bool Function() onCommit;
  final bool isError;

  static const Key knobKey = Key('ds_swipe_track_knob');
  static const Key checkKey = Key('ds_swipe_track_check');
  static const Key spinnerKey = Key('ds_swipe_track_spinner');
  static const Key waitingKey = Key('ds_swipe_track_waiting');

  static const double height = 64;
  static const double knobSize = 56;
  static const double inset = 4;
  static const double armFraction = 0.85;
  static const double _labelLeftPad = 52;
  static const double _iconSize = 22;
  static const Duration _fadeDuration = Duration(milliseconds: 300);
  static const Duration springDuration = Duration(milliseconds: 550);

  @override
  State<DsSwipeTrack> createState() => _DsSwipeTrackState();
}

class _DsSwipeTrackState extends State<DsSwipeTrack> with SingleTickerProviderStateMixin {
  late final AnimationController _spring = AnimationController(
    vsync: this,
    duration: DsSwipeTrack.springDuration,
  );
  final ValueNotifier<double> _frac = ValueNotifier(0);
  double _springFrom = 0;
  bool _dragging = false;
  bool _armed = false;
  bool _committed = false;
  double _startX = 0;
  double _startFrac = 0;

  bool get _locked =>
      widget.state == DsSwipeTrackState.sending || widget.state == DsSwipeTrackState.done;

  @override
  void initState() {
    super.initState();
    _spring.addListener(_onSpring);
    if (_locked) _frac.value = 1;
  }

  void _onSpring() {
    _frac.value = _springFrom * (1 - DsMotion.springOvershoot.transform(_spring.value));
  }

  @override
  void didUpdateWidget(DsSwipeTrack old) {
    super.didUpdateWidget(old);
    if (widget.state == old.state) return;
    if (old.state == DsSwipeTrackState.waiting && widget.state == DsSwipeTrackState.ready) {
      HapticFeedback.selectionClick();
    }
    if (!_locked && _dragging) {
      _dragging = false;
      _armed = false;
      _springBack();
    } else if (_locked) {
      _spring.stop();
      _dragging = false;
      _armed = false;
      _frac.value = 1;
    } else if (_committed ||
        old.state == DsSwipeTrackState.sending ||
        old.state == DsSwipeTrackState.done) {
      _committed = false;
      _springBack();
    }
  }

  void _springBack() {
    _armed = false;
    if (MediaQuery.disableAnimationsOf(context)) {
      _spring.stop();
      _frac.value = 0;
      return;
    }
    _springFrom = _frac.value;
    _spring.forward(from: 0);
  }

  void _commit() {
    if (!_canDrag) return;
    _spring.stop();
    _frac.value = 1;
    final proceeded = widget.onCommit();
    setState(() {
      _committed = proceeded;
      _armed = false;
      _dragging = false;
    });
    if (!proceeded) _springBack();
  }

  bool _rtl = false;
  double get _sign => _rtl ? -1 : 1;

  bool get _canDrag => widget.state == DsSwipeTrackState.ready && !_committed;

  void _onStart(DragStartDetails d) {
    if (!_canDrag) return;
    _spring.stop();
    _startX = d.globalPosition.dx;
    _rtl = Directionality.of(context) == TextDirection.rtl;
    _startFrac = _frac.value;
    setState(() => _dragging = true);
  }

  void _onUpdate(DragUpdateDetails d, double travel) {
    if (!_dragging || travel <= 0) return;
    final f = (_startFrac + (_sign * (d.globalPosition.dx - _startX)) / travel).clamp(0.0, 1.0);
    _frac.value = f;
    final armed = f > DsSwipeTrack.armFraction;
    if (armed != _armed) {
      armed ? HapticFeedback.lightImpact() : HapticFeedback.selectionClick();
      setState(() => _armed = armed);
    }
  }

  void _onEnd() {
    if (!_dragging) return;
    if (_armed) {
      _commit();
    } else {
      _onCancel();
    }
  }

  void _onCancel() {
    if (!_dragging) return;
    setState(() {
      _dragging = false;
      _armed = false;
    });
    _springBack();
  }

  @override
  void dispose() {
    _spring.dispose();
    _frac.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final state = widget.state;
    final sent = state == DsSwipeTrackState.sending || state == DsSwipeTrackState.done;
    final waiting = state == DsSwipeTrackState.waiting;
    final ready = state == DsSwipeTrackState.ready;
    final live = ready || waiting;
    final dark = sent || _armed || _committed;

    final trackBg = sent
        ? ds.brand.brandBackgroundPrimary
        : live
        ? ds.brand.brandBackgroundSecondary
        : ds.color.globalBackgroundMuted;
    final ink = sent
        ? ds.color.globalForegroundInversePrimary
        : live
        ? ds.brand.brandForegroundSecondary
        : widget.isError
        ? ds.color.systemNegativeForegroundPrimary
        : ds.color.globalForegroundSecondary;
    final knobBg = dark
        ? ds.brand.brandForegroundSecondary
        : live
        ? ds.brand.brandBackgroundPrimary
        : ds.color.stateDisabled;

    final sending = state == DsSwipeTrackState.sending;
    final text = sending
        ? widget.sendingLabel
        : waiting
        ? widget.waitingLabel
        : _dragging && _armed
        ? widget.armedLabel
        : widget.label;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final fade = reduce ? Duration.zero : DsSwipeTrack._fadeDuration;

    return Semantics(
      container: true,
      button: true,
      enabled: ready && !_committed,
      liveRegion: waiting,
      label: text,
      onTap: _canDrag ? _commit : null,
      child: ExcludeSemantics(
        // No second send: the whole track stops taking input once a send is under way.
        child: IgnorePointer(
          ignoring: _locked || _committed,
          child: LayoutBuilder(
            builder: (context, c) {
              final travel = c.maxWidth - 2 * DsSwipeTrack.inset - DsSwipeTrack.knobSize;
              return AnimatedContainer(
                duration: fade,
                curve: DsMotion.fade,
                height: DsSwipeTrack.height,
                decoration: BoxDecoration(
                  color: trackBg,
                  borderRadius: BorderRadius.circular(ds.radius.full),
                ),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Padding(
                        padding: EdgeInsetsDirectional.only(
                          start: sending ? 0 : DsSwipeTrack._labelLeftPad,
                        ),
                        child: Center(
                          child: sending
                              ? SizedBox.square(
                                  key: DsSwipeTrack.spinnerKey,
                                  dimension: DsSwipeTrack._iconSize,
                                  child: DsSpinner(color: ink, strokeWidth: 2.5),
                                )
                              : AnimatedSwitcher(
                                  duration: fade,
                                  child: KeyedSubtree(
                                    key: ValueKey(waiting),
                                    child: DsText.headline(
                                      text,
                                      color: ink,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    ),
                    ValueListenableBuilder<double>(
                      valueListenable: _frac,
                      builder: (context, f, child) => PositionedDirectional(
                        start: DsSwipeTrack.inset + f * travel,
                        top: DsSwipeTrack.inset,
                        child: child!,
                      ),
                      child: GestureDetector(
                        key: DsSwipeTrack.knobKey,
                        behavior: HitTestBehavior.opaque,
                        dragStartBehavior: DragStartBehavior.down,
                        onHorizontalDragStart: _onStart,
                        onHorizontalDragUpdate: (d) => _onUpdate(d, travel),
                        onHorizontalDragEnd: (_) => _onEnd(),
                        onHorizontalDragCancel: _onCancel,
                        child: Listener(
                          onPointerCancel: (_) => _onCancel(),
                          child: AnimatedContainer(
                            duration: fade,
                            curve: DsMotion.fade,
                            width: DsSwipeTrack.knobSize,
                            height: DsSwipeTrack.knobSize,
                            decoration: BoxDecoration(
                              color: knobBg,
                              borderRadius: BorderRadius.circular(ds.radius.full),
                            ),
                            alignment: Alignment.center,
                            child: waiting
                                ? SizedBox.square(
                                    key: DsSwipeTrack.waitingKey,
                                    dimension: DsSwipeTrack._iconSize - 4,
                                    child: DsSpinner(
                                      color: ds.color.globalForegroundInversePrimary,
                                      strokeWidth: 2.5,
                                    ),
                                  )
                                : DsPlainIcon(
                                    state == DsSwipeTrackState.done
                                        ? PhosphorIconsBold.check
                                        : (Directionality.of(context) == TextDirection.rtl
                                              ? PhosphorIconsBold.arrowLeft
                                              : PhosphorIconsBold.arrowRight),
                                    key: state == DsSwipeTrackState.done
                                        ? DsSwipeTrack.checkKey
                                        : null,
                                    size: DsSwipeTrack._iconSize,
                                    color: ds.color.globalForegroundInversePrimary,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
