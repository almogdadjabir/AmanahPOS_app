import 'dart:async' show scheduleMicrotask;
import 'ds_plain_icon.dart';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, listEquals;
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../theme/ds_context.dart';
import '../theme/ds_effects.dart';
import 'ds_badge.dart';
import 'ds_collapsible_nav.dart';
import 'ds_pressable.dart';
import 'ds_text.dart';

class DsBottomNavItem {
  const DsBottomNavItem({
    required this.icon,
    required this.label,
    this.activeIcon,
    this.badge,
    this.glyph,
  });

  final IconData icon;
  final IconData? activeIcon;
  final String label;
  final String? badge;
  final Widget Function(Color color, double size)? glyph;
}

class DsBottomNavAction {
  const DsBottomNavAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.activeIcon,
    this.showLabel = true,
  });

  final Widget icon;
  final Widget? activeIcon;
  final String label;
  final VoidCallback onPressed;
  final bool showLabel;
}

class DsBottomNav extends StatefulWidget {
  const DsBottomNav({
    required this.items,
    required this.selectedIndex,
    required this.onChanged,
    this.action,
    this.isActionSelected = false,
    this.collapsed,
    this.onExpand,
    super.key,
  });

  final List<DsBottomNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final DsBottomNavAction? action;
  final bool isActionSelected;
  final bool? collapsed;
  final VoidCallback? onExpand;

  static const double _homeIndicatorOverlap = 10;

  // Figma: pill 24 off the screen edge; iOS may overlap its home indicator, Android buttons never.
  static EdgeInsets paddingOf(BuildContext context) {
    final ds = context.ds;
    final inset = MediaQuery.paddingOf(context).bottom;
    final overlap = defaultTargetPlatform == TargetPlatform.iOS ? _homeIndicatorOverlap : 0;
    return EdgeInsets.fromLTRB(
      ds.space.xl,
      ds.space.sm,
      ds.space.xl,
      math.max(ds.space.xl, inset - overlap),
    );
  }

  @override
  State<DsBottomNav> createState() => _DsBottomNavState();
}

class _DsBottomNavState extends State<DsBottomNav> with TickerProviderStateMixin {
  static const double _iconSize = 32;
  static const double _pillPadding = 4;
  static const double _itemPaddingX = 4;
  static const double _itemPaddingBottom = 4;
  static const double _itemHeight = 56;
  static const double _badgeOverhang = 10;
  static const double _actionSize = 64;
  static const double _actionGlowBlur = 8;
  static const double _actionGlowSpread = -2;
  static const double _collapsedSize = 52;
  static const double _collapsedTab = 48;

  static const Alignment _actionGradientCenter = Alignment(-0.59, -0.84);
  static const double _actionGradientRadius = 1.07;

  static const Duration _glide = Duration(milliseconds: 380);
  static const Curve _glideCurve = Curves.easeInOutCubic;
  static const Duration _popIn = Duration(milliseconds: 200);
  static const Duration _popOut = Duration(milliseconds: 320);
  static const Duration _pillFade = Duration(milliseconds: 200);
  static const double _popScale = 0.10;
  static const double _flickVelocity = 300;

  static final SpringDescription _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 380,
  );

  late final AnimationController _fold = AnimationController(vsync: this);
  late final Animation<double> _rowOpacity = ReverseAnimation(
    CurvedAnimation(
      parent: _fold,
      curve: const Interval(0, 0.55, curve: Curves.easeOut),
    ),
  );
  late final Animation<double> _tabIn = CurvedAnimation(
    parent: _fold,
    curve: const Interval(0.3, 1, curve: Curves.easeOut),
  );
  late final Animation<double> _tabScale = _tabIn.drive(Tween(begin: 0.7, end: 1));
  late final Animation<double> _labelIn = ReverseAnimation(
    CurvedAnimation(parent: _fold, curve: const Interval(0, 0.6)),
  );

  late final AnimationController _slide = AnimationController(vsync: this)
    ..addListener(_onSlide)
    ..addStatusListener(_onSlideStatus);
  late final AnimationController _pop = AnimationController(vsync: this);
  double _glideStart = 0;
  // Logical index space; the track maps it to screen x per text direction.
  late final ValueNotifier<double> _position = ValueNotifier(
    widget.selectedIndex.clamp(0, _last).toDouble(),
  )..addListener(_syncLit);
  late bool _showPill = widget.selectedIndex >= 0;
  late int _lit = widget.selectedIndex.clamp(-1, _last);
  double? _glideEnd;
  double _downX = 0;
  double _lastX = 0;
  bool _pressed = false;
  bool _cancelPending = false;
  bool _rtl = false;

  DsCollapsibleNavController? _scope;
  bool _initialised = false;
  bool _collapsed = false;
  bool _showRow = true;
  bool _showTab = false;

  bool get _target => widget.collapsed ?? _scope?.value ?? false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bindScope();
  }

  @override
  void didUpdateWidget(DsBottomNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    _bindScope();
    if (widget.items.length != oldWidget.items.length) {
      _slide.stop();
      _position.value = _position.value.clamp(0, _last).toDouble();
      _syncLit();
    }
    if (widget.selectedIndex != oldWidget.selectedIndex && !_pressed) _follow();
  }

  int get _last => math.max(widget.items.length - 1, 0);

  bool get _still => MediaQuery.disableAnimationsOf(context);

  void _onSlide() => _position.value = lerpDouble(
    _glideStart,
    _glideEnd ?? _glideStart,
    _glideCurve.transform(_slide.value),
  )!;

  void _onSlideStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) _reconcileAfterFrame();
  }

  void _syncLit() {
    final lit = _showPill ? _position.value.round().clamp(0, _last) : -1;
    if (lit != _lit && mounted) setState(() => _lit = lit);
  }

  void _setShowPill(bool show) {
    if (show == _showPill) return;
    setState(() => _showPill = show);
    _syncLit();
  }

  void _follow() {
    final selected = widget.selectedIndex;
    if (selected < 0) {
      if (!_slide.isAnimating) _setShowPill(false);
      return;
    }
    if (!_showPill) {
      _slide.stop();
      _position.value = selected.toDouble();
      _setShowPill(true);
      return;
    }
    // The user's own pick is already gliding here; restarting would stall the curve.
    if (_slide.isAnimating && _glideEnd == selected) return;
    _glideTo(selected.toDouble());
  }

  // Pushed destinations never become the selection, so the pill glides back.
  void _reconcileAfterFrame() {
    SchedulerBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted || _pressed || _slide.isAnimating) return;
        _restore();
      })
      ..ensureVisualUpdate();
  }

  void _restore() {
    final selected = widget.selectedIndex;
    if (selected < 0) {
      _setShowPill(false);
    } else {
      _glideTo(selected.toDouble());
    }
  }

  bool _glideTo(double end) {
    _slide.stop();
    final start = _position.value;
    final distance = (end - start).abs();
    if (distance < 0.001) return false;
    _glideStart = start;
    _glideEnd = end;
    final total = _glide.inMilliseconds;
    final ms = (total * (0.65 + 0.35 * distance.clamp(0.0, 1.0))).round().clamp(
      (total * 0.65).round(),
      total,
    );
    _slide.duration = _still ? Duration.zero : Duration(milliseconds: ms);
    _slide.forward(from: 0);
    return true;
  }

  void _choose(int index) {
    final gliding = _glideTo(index.toDouble());
    widget.onChanged(index);
    if (!gliding) _reconcileAfterFrame();
  }

  // The track can unmount mid-gesture (fold), and its recognizers then never call back.
  void _releaseGesture() {
    if (!_pressed && _pop.value == 0) return;
    _pressed = false;
    _cancelPending = false;
    _popTo(0, _popOut);
    _reconcileAfterFrame();
  }

  void _popTo(double target, Duration duration) => _pop.animateTo(
    target,
    duration: _still ? Duration.zero : duration,
    curve: Curves.easeOutCubic,
  );

  double _fractionAt(double dx, double slot) {
    final visual = ((dx - slot / 2) / slot).clamp(0.0, _last.toDouble());
    return _rtl ? _last - visual : visual;
  }

  void _onDown(double dx, double slot) {
    if (slot <= 0 || widget.items.length <= 1) return;
    _pressed = true;
    _cancelPending = false;
    _downX = _lastX = dx;
    final target = _fractionAt(dx, slot);
    if (!_showPill) {
      _slide.stop();
      _position.value = target;
      _setShowPill(true);
      return;
    }
    _glideTo(target);
  }

  void _onDragStart() {
    if (widget.items.length <= 1) return;
    _popTo(1, _popIn);
  }

  void _onDragUpdate(double dx, double slot) {
    if (slot <= 0 || widget.items.length <= 1) return;
    _slide.stop();
    _lastX = dx;
    _position.value = _fractionAt(dx, slot);
  }

  void _onDragEnd(DragEndDetails details) {
    _pressed = false;
    if (widget.items.length <= 1) return;
    _popTo(0, _popOut);
    // Won by default after the tap gave up on a vertical swipe; not a slide.
    if ((_lastX - _downX).abs() < kTouchSlop) {
      _restore();
      return;
    }
    final velocity = (details.primaryVelocity ?? 0) * (_rtl ? -1 : 1);
    final position = _position.value;
    final int target;
    if (velocity > _flickVelocity) {
      target = (position.floor() + 1).clamp(0, _last);
    } else if (velocity < -_flickVelocity) {
      target = (position.ceil() - 1).clamp(0, _last);
    } else {
      target = position.round().clamp(0, _last);
    }
    _choose(target);
  }

  // A tap also cancels the drag first, so wait for it; an abandoned touch selects nothing.
  void _onDragCancel() {
    _pressed = false;
    _popTo(0, _popOut);
    if (widget.items.length <= 1) return;
    _cancelPending = true;
    scheduleMicrotask(() {
      if (!mounted || !_cancelPending) return;
      _cancelPending = false;
      _restore();
    });
  }

  void _onTapUp(double dx, double slot) {
    _cancelPending = false;
    _pressed = false;
    if (slot <= 0 || widget.items.length <= 1) return;
    final visual = (dx / slot).floor().clamp(0, _last);
    _choose(_rtl ? _last - visual : visual);
  }

  void _bindScope() {
    final scope = widget.collapsed == null ? DsCollapsibleNav.maybeOf(context) : null;
    if (scope != _scope) {
      _scope?.removeListener(_onScope);
      _scope = scope?..addListener(_onScope);
    }
    _settle();
  }

  void _onScope() {
    if (mounted) setState(_settle);
  }

  void _settle() {
    final target = _target;
    if (!_initialised) {
      _initialised = true;
      _jump(target);
      return;
    }
    if (target == _collapsed) return;
    _collapsed = target;
    if (target) _releaseGesture();
    if (target) {
      _showTab = true;
    } else {
      _showRow = true;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _jump(target);
      return;
    }
    final end = target ? 1.0 : 0.0;
    _fold.animateWith(SpringSimulation(_spring, _fold.value, end, _fold.velocity)).then((_) {
      if (!mounted) return;
      _fold.value = end;
      setState(() => target ? _showRow = false : _showTab = false);
    });
  }

  void _jump(bool collapsed) {
    _collapsed = collapsed;
    _showRow = !collapsed;
    _showTab = collapsed;
    _fold.value = collapsed ? 1 : 0;
  }

  void _expand() => (widget.onExpand ?? _scope?.expand)?.call();

  @override
  void dispose() {
    _scope?.removeListener(_onScope);
    _fold.dispose();
    _slide.dispose();
    _pop.dispose();
    _position.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();

    final ds = context.ds;
    final barHeight = ds.space(_itemHeight + 2 * _pillPadding);

    return RepaintBoundary(
      child: SizedBox(
        height: barHeight,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final action = widget.action;
            final actionEdge = ds.space(_actionSize);
            final geometry = _Geometry(
              barHeight: barHeight,
              pillWidth: action == null
                  ? constraints.maxWidth
                  : constraints.maxWidth - ds.space.xs2 - actionEdge,
              actionEdge: actionEdge,
              collapsedEdge: ds.space(_collapsedSize),
              rtl: Directionality.of(context) == TextDirection.rtl,
            );
            _rtl = geometry.rtl;
            return Row(
              children: [
                SizedBox(width: geometry.pillWidth, child: _pill(ds, geometry)),
                if (action != null) ...[const Spacer(), _action(ds, action, geometry)],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _pill(DsTokens ds, _Geometry g) {
    final c = ds.color;
    final items = widget.items;
    final selected = widget.selectedIndex;
    final pad = ds.space(_pillPadding);
    final rowWidth = g.pillWidth - 2 * pad;
    final slot = rowWidth / items.length;

    var shift = 0.0;
    if (selected >= 0) {
      final visual = g.rtl ? items.length - 1 - selected : selected;
      shift = (g.pillAt(1).center.dx - pad - (visual + 0.5) * slot) / rowWidth;
    }

    return CustomPaint(
      painter: _PillPainter(
        geometry: g,
        fold: _fold,
        fill: c.globalBackgroundElevated,
        stroke: c.strokeHcOnlyDefault,
        shadows: DsEffects.shadowDefault(c.shadowDefault),
      ),
      child: ClipRRect(
        clipper: _PillClipper(geometry: g, fold: _fold, bleed: ds.space(_badgeOverhang)),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (_showRow)
              Positioned(
                left: pad,
                top: 0,
                width: rowWidth,
                height: g.barHeight,
                child: IgnorePointer(
                  ignoring: _collapsed,
                  child: ExcludeSemantics(
                    excluding: _collapsed,
                    child: FadeTransition(
                      opacity: _rowOpacity,
                      child: SlideTransition(
                        position: _fold.drive(Tween(begin: Offset.zero, end: Offset(shift, 0))),
                        child: _track(ds, rowWidth, g.barHeight),
                      ),
                    ),
                  ),
                ),
              ),
            if (_showTab)
              Positioned.fromRect(
                rect: g.pillAt(1),
                child: IgnorePointer(
                  ignoring: !_collapsed,
                  child: Semantics(
                    container: true,
                    button: true,
                    label: selected >= 0 ? items[selected].label : null,
                    onTap: _expand,
                    excludeSemantics: true,
                    child: DsPressable(
                      onPressed: _expand,
                      excludeFromSemantics: true,
                      child: Center(
                        child: FadeTransition(
                          opacity: _tabIn,
                          child: ScaleTransition(
                            scale: _tabScale,
                            child: selected >= 0
                                ? _foldedTab(ds, items[selected])
                                : const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _track(DsTokens ds, double width, double height) {
    final items = widget.items;
    final slot = width / items.length;
    final pillHeight = ds.space(_itemHeight);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onHorizontalDragDown: (d) => _onDown(d.localPosition.dx, slot),
      onHorizontalDragStart: (_) => _onDragStart(),
      onHorizontalDragUpdate: (d) => _onDragUpdate(d.localPosition.dx, slot),
      onHorizontalDragEnd: _onDragEnd,
      onHorizontalDragCancel: _onDragCancel,
      onTapUp: (d) => _onTapUp(d.localPosition.dx, slot),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            top: (height - pillHeight) / 2,
            width: slot,
            height: pillHeight,
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: _showPill ? 1 : 0,
                duration: _still ? Duration.zero : _pillFade,
                child: RepaintBoundary(child: _indicator(ds, slot)),
              ),
            ),
          ),
          Positioned.fill(
            child: Center(
              child: Row(
                children: [
                  for (final (index, item) in items.indexed)
                    Expanded(child: _item(ds, index, item)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _indicator(DsTokens ds, double slot) {
    final color = ds.brand.brandBackgroundPrimary;
    final resting = [
      BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 8, offset: const Offset(0, 3)),
    ];
    final lifted = [
      BoxShadow(
        color: const Color(0xFF000000).withValues(alpha: 0.26),
        blurRadius: 18,
        offset: const Offset(0, 7),
        spreadRadius: 1.2,
      ),
      BoxShadow(
        color: color.withValues(alpha: 0.50),
        blurRadius: 14,
        offset: const Offset(0, 4),
        spreadRadius: 0.5,
      ),
    ];

    return AnimatedBuilder(
      animation: Listenable.merge([_position, _pop]),
      builder: (context, _) {
        final position = _position.value.clamp(0.0, _last.toDouble());
        final visual = _rtl ? _last - position : position;
        final pop = _pop.value;
        return Transform.translate(
          offset: Offset(visual * slot, 0),
          child: Transform.scale(
            scale: 1 + _popScale * pop,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(ds.radius.full),
                boxShadow: BoxShadow.lerpList(resting, lifted, pop.clamp(0.0, 1.0)),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _foldedTab(DsTokens ds, DsBottomNavItem item) => Container(
    width: ds.space(_collapsedTab),
    height: ds.space(_collapsedTab),
    alignment: Alignment.center,
    decoration: BoxDecoration(color: ds.brand.brandBackgroundPrimary, shape: BoxShape.circle),
    child: _glyph(ds, item, ds.color.globalForegroundOnAccent, selected: true),
  );

  Widget _glyph(DsTokens ds, DsBottomNavItem item, Color color, {required bool selected}) {
    final size = ds.space(_iconSize);
    final glyph = item.glyph;
    if (glyph != null) return SizedBox.square(dimension: size, child: glyph(color, size));
    return DsPlainIcon(selected ? item.activeIcon ?? item.icon : item.icon, size: size, color: color);
  }

  Widget _item(DsTokens ds, int index, DsBottomNavItem item) {
    final c = ds.color;
    final isSelected = index == _lit;
    final foreground = isSelected ? c.globalForegroundOnAccent : c.globalForegroundSecondary;

    final content = Container(
      constraints: BoxConstraints(minHeight: ds.space(_itemHeight)),
      padding: EdgeInsets.fromLTRB(
        ds.space(_itemPaddingX),
        0,
        ds.space(_itemPaddingX),
        ds.space(_itemPaddingBottom),
      ),
      child: Align(
        heightFactor: 1,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _glyph(ds, item, foreground, selected: isSelected),
            DsText.caption2(
              item.label,
              color: foreground,
              maxLines: 1,
              align: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );

    final badge = item.badge;

    return Semantics(
      container: true,
      button: true,
      selected: isSelected,
      label: badge == null ? item.label : '${item.label}, $badge',
      excludeSemantics: true,
      onTap: () => _choose(index),
      child: badge == null
          ? content
          : Stack(
              clipBehavior: Clip.none,
              alignment: AlignmentDirectional.topEnd,
              children: [
                content,
                PositionedDirectional(
                  top: -ds.space(_badgeOverhang),
                  end: -ds.space(_badgeOverhang),
                  child: DsBadge.text(badge.toUpperCase(), type: DsBadgeType.negative),
                ),
              ],
            ),
    );
  }

  Widget _action(DsTokens ds, DsBottomNavAction action, _Geometry g) {
    final c = ds.color;
    final selected = widget.isActionSelected;
    // The icon follows the shrinking circle to the outer edge.
    final nudge = (g.actionEdge - g.collapsedEdge) / 2 / g.actionEdge * (g.rtl ? -1 : 1);

    return Semantics(
      container: true,
      button: true,
      label: action.label,
      selected: selected,
      onTap: action.onPressed,
      excludeSemantics: true,
      child: DsPressable(
        onPressed: action.onPressed,
        excludeFromSemantics: true,
        child: CustomPaint(
          painter: _ActionPainter(
            geometry: g,
            fold: _fold,
            fill: c.globalBackgroundElevated,
            stroke: c.strokeHcOnlyDefault,
            gradient: selected
                ? RadialGradient(
                    center: _actionGradientCenter,
                    radius: _actionGradientRadius,
                    colors: [
                      c.accentVioletForegroundPrimary,
                      c.accentVioletBackgroundPrimary,
                      c.accentSkyForegroundPrimary,
                      c.accentVioletForegroundPrimary,
                    ],
                    stops: const [0, 0.34, 0.67, 1],
                  )
                : null,
            shadows: selected
                ? [
                    BoxShadow(
                      color: c.accentVioletBackgroundPrimary,
                      blurRadius: _actionGlowBlur,
                      spreadRadius: _actionGlowSpread,
                    ),
                  ]
                : DsEffects.shadowDefault(c.shadowDefault),
          ),
          child: SlideTransition(
            position: _fold.drive(Tween(begin: Offset.zero, end: Offset(nudge, 0))),
            child: SizedBox.square(
              dimension: g.actionEdge,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox.square(
                      dimension: ds.space(_iconSize),
                      child: selected ? action.activeIcon ?? action.icon : action.icon,
                    ),
                    if (action.showLabel && _showRow)
                      SizeTransition(
                        sizeFactor: _labelIn,
                        alignment: Alignment.topCenter,
                        child: FadeTransition(
                          opacity: _labelIn,
                          child: DsText.caption2(
                            action.label,
                            color: selected
                                ? c.globalForegroundOnAccent
                                : c.globalForegroundPrimary,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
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

@immutable
class _Geometry {
  const _Geometry({
    required this.barHeight,
    required this.pillWidth,
    required this.actionEdge,
    required this.collapsedEdge,
    required this.rtl,
  });

  final double barHeight;
  final double pillWidth;
  final double actionEdge;
  final double collapsedEdge;
  final bool rtl;

  Rect pillAt(double t) {
    final width = lerpDouble(pillWidth, collapsedEdge, t)!;
    final height = lerpDouble(barHeight, collapsedEdge, t)!;
    return Rect.fromLTWH(rtl ? pillWidth - width : 0, (barHeight - height) / 2, width, height);
  }

  Rect actionAt(double t) {
    final edge = lerpDouble(actionEdge, collapsedEdge, t)!;
    return Rect.fromLTWH(rtl ? 0 : actionEdge - edge, (barHeight - edge) / 2, edge, edge);
  }

  @override
  bool operator ==(Object other) =>
      other is _Geometry &&
      other.barHeight == barHeight &&
      other.pillWidth == pillWidth &&
      other.actionEdge == actionEdge &&
      other.collapsedEdge == collapsedEdge &&
      other.rtl == rtl;

  @override
  int get hashCode => Object.hash(barHeight, pillWidth, actionEdge, collapsedEdge, rtl);
}

RRect _capsule(Rect rect) => RRect.fromRectAndRadius(rect, Radius.circular(rect.shortestSide / 2));

void _paintSurface(
  Canvas canvas,
  RRect shape, {
  required Color fill,
  required Color stroke,
  required List<BoxShadow> shadows,
  Gradient? gradient,
}) {
  for (final shadow in shadows) {
    canvas.drawRRect(shape.shift(shadow.offset).inflate(shadow.spreadRadius), shadow.toPaint());
  }
  final paint = Paint();
  if (gradient != null) {
    paint.shader = gradient.createShader(shape.outerRect);
  } else {
    paint.color = fill;
  }
  canvas.drawRRect(shape, paint);
  if (stroke.a > 0) {
    canvas.drawRRect(
      shape.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = stroke,
    );
  }
}

class _PillPainter extends CustomPainter {
  _PillPainter({
    required this.geometry,
    required this.fold,
    required this.fill,
    required this.stroke,
    required this.shadows,
  }) : super(repaint: fold);

  final _Geometry geometry;
  final Animation<double> fold;
  final Color fill;
  final Color stroke;
  final List<BoxShadow> shadows;

  @override
  void paint(Canvas canvas, Size size) => _paintSurface(
    canvas,
    _capsule(geometry.pillAt(fold.value)),
    fill: fill,
    stroke: stroke,
    shadows: shadows,
  );

  @override
  bool hitTest(Offset position) => _capsule(geometry.pillAt(fold.value)).contains(position);

  @override
  bool shouldRepaint(_PillPainter old) =>
      old.geometry != geometry ||
      old.fold != fold ||
      old.fill != fill ||
      old.stroke != stroke ||
      !listEquals(old.shadows, shadows);
}

class _ActionPainter extends CustomPainter {
  _ActionPainter({
    required this.geometry,
    required this.fold,
    required this.fill,
    required this.stroke,
    required this.shadows,
    this.gradient,
  }) : super(repaint: fold);

  final _Geometry geometry;
  final Animation<double> fold;
  final Color fill;
  final Color stroke;
  final List<BoxShadow> shadows;
  final Gradient? gradient;

  @override
  void paint(Canvas canvas, Size size) => _paintSurface(
    canvas,
    _capsule(geometry.actionAt(fold.value)),
    fill: fill,
    stroke: stroke,
    shadows: shadows,
    gradient: gradient,
  );

  @override
  bool shouldRepaint(_ActionPainter old) =>
      old.geometry != geometry ||
      old.fold != fold ||
      old.fill != fill ||
      old.stroke != stroke ||
      old.gradient != gradient ||
      !listEquals(old.shadows, shadows);
}

class _PillClipper extends CustomClipper<RRect> {
  _PillClipper({required this.geometry, required this.fold, required this.bleed})
    : super(reclip: fold);

  final _Geometry geometry;
  final Animation<double> fold;
  final double bleed;

  @override
  RRect getClip(Size size) {
    final t = fold.value;
    final hug = (t / 0.15).clamp(0.0, 1.0);
    final rect = geometry.pillAt(t).inflate(bleed * (1 - hug));
    return RRect.fromRectAndRadius(rect, Radius.circular(rect.shortestSide / 2 * hug));
  }

  @override
  bool shouldReclip(_PillClipper old) =>
      old.geometry != geometry || old.fold != fold || old.bleed != bleed;
}
