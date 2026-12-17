import 'package:flutter/gestures.dart';
import 'ds_plain_icon.dart';
import 'package:flutter/material.dart';

import '../generated/ds_primitives.g.dart';
import '../theme/ds_context.dart';
import '../theme/ds_layers.dart';
import 'ds_gap.dart';
import 'ds_pressable.dart';
import 'ds_scope.dart';
import 'ds_text.dart';

class DsSegment {
  const DsSegment(this.label, {this.icon});

  final String label;
  final IconData? icon;
}

class DsSegmentedControl extends StatefulWidget {
  const DsSegmentedControl({
    required this.segments,
    this.selectedIndex,
    this.onChanged,
    this.controller,
    this.labelSelectedOnly = false,
    this.showAllLabelsWhenFit = false,
    super.key,
  });

  final List<DsSegment> segments;
  final int? selectedIndex;
  final ValueChanged<int>? onChanged;
  final TabController? controller;

  /// Only the selected segment shows its label (and takes the spare width);
  /// the others are their icon alone. Every segment needs an icon. Tap only.
  final bool labelSelectedOnly;

  /// With [labelSelectedOnly]: when every label fits the width (measured with
  /// the real text scale), all of them show, with their icons or, when the
  /// icons do not fit as well, as text alone; only when even that is too wide
  /// does it fall back to the selected label alone.
  final bool showAllLabelsWhenFit;

  @override
  State<DsSegmentedControl> createState() => _DsSegmentedControlState();
}

class _DsSegmentedControlState extends State<DsSegmentedControl>
    with SingleTickerProviderStateMixin {
  static const double _trackPadding = 2;
  static const double _segmentPaddingX = 6;
  static const double _segmentPaddingY = 10;
  static const double _iconSize = 24;
  static const double _gap = DsSpace.xs2;
  static const double _collapsedWidth = 56;
  static const double _flingLookahead = 0.15;
  static const Duration _slide = Duration(milliseconds: 220);

  late final AnimationController _thumb = AnimationController.unbounded(
    vsync: this,
    value: (widget.selectedIndex ?? 0).toDouble(),
  );
  TabController? _tabs;
  bool _local = false;
  bool _dragging = false;
  double _step = 0;

  int get _lastIndex => widget.segments.length - 1;

  int get _index => _tabs?.index ?? widget.selectedIndex ?? 0;

  bool get _enabled => _tabs != null || widget.onChanged != null;

  @override
  void initState() {
    super.initState();
    // Create the thumb now: the label-selected-only form never reads it, and
    // creating a ticker for the first time inside dispose() throws.
    _thumb;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bindController();
  }

  @override
  void didUpdateWidget(DsSegmentedControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    _bindController();
    if (_tabs == null && !_local && widget.selectedIndex != oldWidget.selectedIndex) {
      _slideTo(_index);
    }
  }

  @override
  void dispose() {
    _unbindController();
    _thumb.dispose();
    super.dispose();
  }

  void _bindController() {
    final next =
        widget.controller ??
        (widget.selectedIndex == null ? DefaultTabController.maybeOf(context) : null);
    assert(
      next != null || widget.selectedIndex != null,
      'DsSegmentedControl needs a selectedIndex, a controller, or a DefaultTabController.',
    );
    assert(next == null || next.length == widget.segments.length);
    if (next == _tabs) return;
    _unbindController();
    _tabs = next;
    if (next == null) return;
    next.addListener(_onTabsIndex);
    next.animation!.addListener(_onTabsTick);
    _thumb.value = next.animation!.value;
  }

  void _unbindController() {
    _tabs?.removeListener(_onTabsIndex);
    _tabs?.animation?.removeListener(_onTabsTick);
  }

  void _onTabsTick() {
    if (!_local) _thumb.value = _tabs!.animation!.value;
  }

  void _onTabsIndex() {
    setState(() {});
    _maybeRelease();
  }

  void _slideTo(int index) {
    final target = index.toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      _thumb.value = target;
    } else {
      _thumb.animateTo(target, duration: _slide, curve: Curves.easeOut);
    }
  }

  void _select(int index) {
    final tabs = _tabs;
    if (tabs != null) {
      if (index != tabs.index) {
        tabs.animateTo(index);
        widget.onChanged?.call(index);
      }
      return _settleLocal();
    }
    _slideTo(index);
    if (index == widget.selectedIndex) {
      _local = false;
      return;
    }
    widget.onChanged?.call(index);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _local = false;
      if (mounted && !_dragging && widget.selectedIndex != index) _slideTo(_index);
    });
  }

  void _settleLocal() {
    _slideTo(_index);
    _thumb
      ..removeStatusListener(_releaseWhenSettled)
      ..addStatusListener(_releaseWhenSettled);
    _maybeRelease();
  }

  void _releaseWhenSettled(AnimationStatus status) {
    if (status.isAnimating) return;
    _thumb.removeStatusListener(_releaseWhenSettled);
    _maybeRelease();
  }

  void _maybeRelease() {
    if (!_local || _dragging || _thumb.isAnimating) return;
    final tabs = _tabs;
    if (tabs != null && tabs.indexIsChanging) return;
    _local = false;
    if (tabs != null) _thumb.value = tabs.animation!.value;
  }

  void _onDragStart(DragStartDetails _) {
    _dragging = true;
    _local = true;
    _thumb
      ..removeStatusListener(_releaseWhenSettled)
      ..stop();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_step <= 0) return;
    _thumb.value = (_thumb.value + details.delta.dx / _step).clamp(0, _lastIndex.toDouble());
  }

  void _onDragEnd(DragEndDetails details) {
    _dragging = false;
    final velocity = _step <= 0 ? 0 : details.velocity.pixelsPerSecond.dx / _step;
    _select((_thumb.value + velocity * _flingLookahead).round().clamp(0, _lastIndex));
  }

  void _onDragCancel() {
    _dragging = false;
    _settleLocal();
  }

  void _onTap(int index) {
    final tabs = _tabs;
    if (tabs != null) {
      if (index == tabs.index) return;
      tabs.animateTo(index);
      widget.onChanged?.call(index);
    } else {
      widget.onChanged?.call(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final segments = widget.segments;
    if (segments.isEmpty) return const SizedBox.shrink();

    final ds = context.ds;
    final c = ds.color;
    final radius = BorderRadius.circular(ds.radius.full);
    final gap = ds.space(_gap);
    final canDrag = _enabled && segments.length > 1 && !widget.labelSelectedOnly;

    final inSheet = DsSheetScope.of(context);

    return GestureDetector(
      dragStartBehavior: DragStartBehavior.down,
      onHorizontalDragStart: canDrag ? _onDragStart : null,
      onHorizontalDragUpdate: canDrag ? _onDragUpdate : null,
      onHorizontalDragEnd: canDrag ? _onDragEnd : null,
      onHorizontalDragCancel: canDrag ? _onDragCancel : null,
      child: Container(
        padding: EdgeInsets.all(ds.space(_trackPadding)),
        foregroundDecoration: ShapeDecoration(
          shape: DsShape.adaptive(
            borderRadius: radius,
            side: BorderSide(color: c.strokeHcOnlyDefault, width: DsLayers.hairline(context)),
          ),
        ),
        decoration: ShapeDecoration(
          color: c.globalBackgroundMuted,
          shape: DsShape.adaptive(borderRadius: radius),
        ),
        child: widget.labelSelectedOnly
            ? _expanding(ds)
            : LayoutBuilder(
                builder: (context, constraints) {
                  final width =
                      (constraints.maxWidth - (segments.length - 1) * gap) / segments.length;
                  _step = width + gap;

                  return Stack(
                    children: [
                      // Moves a cached layer per frame: no layout, no repaint, no label rebuild.
                      PositionedDirectional(
                        start: 0,
                        width: width,
                        top: 0,
                        bottom: 0,
                        child: AnimatedBuilder(
                          animation: _thumb,
                          builder: (context, child) => Transform.translate(
                            offset: Offset(
                              _thumb.value *
                                  _step *
                                  (Directionality.of(context) == TextDirection.rtl ? -1 : 1),
                              0,
                            ),
                            child: child,
                          ),
                          child: RepaintBoundary(
                            child: DecoratedBox(decoration: _thumbDecoration(ds, inSheet)),
                          ),
                        ),
                      ),
                      Row(
                        spacing: gap,
                        children: [
                          for (final (index, segment) in segments.indexed)
                            Expanded(child: _segment(context, ds, index, segment)),
                        ],
                      ),
                    ],
                  );
                },
              ),
      ),
    );
  }

  ShapeDecoration _thumbDecoration(DsTokens ds, bool inSheet) => ShapeDecoration(
    color: ds.color.globalBackgroundElevated,
    shape: DsShape.adaptive(
      borderRadius: BorderRadius.circular(ds.radius.xl),
      side: BorderSide(color: ds.color.strokeHcOnlyDefault, width: DsLayers.hairline(context)),
    ),
  );

  Widget _expanding(DsTokens ds) {
    final segments = widget.segments;
    final gap = ds.space(_gap);
    final inSheet = DsSheetScope.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final all = widget.showAllLabelsWhenFit
            ? _allLabelsPlan(context, ds, constraints.maxWidth)
            : null;
        if (all != null) {
          return Row(
            spacing: gap,
            children: [
              for (final (index, segment) in segments.indexed)
                Expanded(
                  flex: all.flex[index],
                  child: DecoratedBox(
                    decoration: index == _index
                        ? _thumbDecoration(ds, inSheet)
                        : ShapeDecoration(
                            shape: DsShape.adaptive(
                              borderRadius: BorderRadius.circular(ds.radius.xl),
                            ),
                          ),
                    child: _segment(
                      context,
                      ds,
                      index,
                      segment,
                      showIcon: all.icons,
                    ),
                  ),
                ),
            ],
          );
        }
        final others = segments.length - 1;
        final collapsed = ds.space(_collapsedWidth);
        final expanded = constraints.maxWidth - others * (collapsed + gap);

        return Row(
          spacing: gap,
          children: [
            for (final (index, segment) in segments.indexed)
              AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : _slide,
                curve: Curves.easeOut,
                width: index == _index ? expanded : collapsed,
                decoration: index == _index
                    ? _thumbDecoration(ds, inSheet)
                    : ShapeDecoration(
                        shape: DsShape.adaptive(borderRadius: BorderRadius.circular(ds.radius.xl)),
                      ),
                child: _segment(context, ds, index, segment, showLabel: index == _index),
              ),
          ],
        );
      },
    );
  }

  /// Each segment's width needs with its label (and icon), or null when the
  /// labels do not all fit [maxWidth] (the selected-only layout then runs).
  ({List<int> flex, bool icons})? _allLabelsPlan(
    BuildContext context,
    DsTokens ds,
    double maxWidth,
  ) {
    final segments = widget.segments;
    final gap = ds.space(_gap);
    final scaler = MediaQuery.textScalerOf(context);
    final dir = Directionality.of(context);
    final style = ds.text.callout;
    final pad = ds.space(_segmentPaddingX) * 2;
    final icon = ds.space(_iconSize) + ds.space.xs;

    final text = <double>[
      for (final s in segments)
        (TextPainter(
          text: TextSpan(text: s.label, style: style),
          textDirection: dir,
          textScaler: scaler,
          maxLines: 1,
        )..layout()).width.ceilToDouble(),
    ];
    final avail = maxWidth - (segments.length - 1) * gap;

    for (final icons in [true, false]) {
      if (icons && segments.any((s) => s.icon == null)) continue;
      final need = [for (final t in text) t + pad + (icons ? icon : 0)];
      // A few pixels of margin: the real label may measure a touch wider.
      if (need.fold<double>(0, (a, b) => a + b) + 6 <= avail) {
        return (flex: [for (final n in need) n.round()], icons: icons);
      }
    }
    return null;
  }

  Widget _segment(
    BuildContext context,
    DsTokens ds,
    int index,
    DsSegment segment, {
    bool showLabel = true,
    bool showIcon = true,
  }) {
    final c = ds.color;
    return Semantics(
      key: ValueKey('ds_segment_${segment.label}'),
      container: true,
      button: true,
      selected: index == _index,
      enabled: _enabled,
      label: showLabel ? null : segment.label,
      child: DsPressable(
        onPressed: _enabled ? () => _onTap(index) : null,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: ds.space(_segmentPaddingX),
            vertical: ds.space(_segmentPaddingY),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (segment.icon != null && showIcon) ...[
                DsPlainIcon(
                  segment.icon,
                  size: ds.space(_iconSize),
                  color: c.globalForegroundPrimary,
                ),
                if (showLabel) DsGap.h(ds.space.xs),
              ],
              if (showLabel)
                Flexible(
                  child: DsText.callout(
                    segment.label,
                    color: c.globalForegroundPrimary,
                    maxLines: 1,
                    align: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class DsTabView extends StatelessWidget {
  const DsTabView({required this.children, this.controller, this.physics, super.key});

  final List<Widget> children;
  final TabController? controller;
  final ScrollPhysics? physics;

  @override
  Widget build(BuildContext context) {
    return TabBarView(
      controller: controller,
      physics: physics,
      children: [for (final child in children) _KeepAlive(child: child)],
    );
  }
}

class _KeepAlive extends StatefulWidget {
  const _KeepAlive({required this.child});

  final Widget child;

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
