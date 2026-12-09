import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

class DsCollapsibleNav extends StatefulWidget {
  const DsCollapsibleNav({required this.child, this.enabled = true, this.resetKey, super.key});

  final Widget child;
  final bool enabled;
  final Object? resetKey;

  static DsCollapsibleNavController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_CollapsibleNavScope>()?.controller;

  @override
  State<DsCollapsibleNav> createState() => _DsCollapsibleNavState();
}

final class DsCollapsibleNavController extends ChangeNotifier implements ValueListenable<bool> {
  DsCollapsibleNavController._();

  bool _collapsed = false;
  bool _locked = false;

  @override
  bool get value => _collapsed;

  void expand() => _set(false);

  void _lock(bool locked) {
    _locked = locked;
    if (locked) _set(false);
  }

  void _set(bool collapsed) {
    if (collapsed && _locked) return;
    if (_collapsed == collapsed) return;
    _collapsed = collapsed;
    notifyListeners();
  }
}

class _DsCollapsibleNavState extends State<DsCollapsibleNav> {
  static const double _intent = 24;
  static const double _topZone = 48;
  static const double _minTravel = 120;
  static const double _minViewportShare = 0.5;

  final DsCollapsibleNavController _controller = DsCollapsibleNavController._();
  double _drift = 0;
  double _screenHeight = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _screenHeight = MediaQuery.sizeOf(context).height;
    _syncLock();
  }

  @override
  void didUpdateWidget(DsCollapsibleNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.resetKey != widget.resetKey) {
      _drift = 0;
      _controller.expand();
    }
    if (oldWidget.enabled != widget.enabled) _syncLock();
  }

  void _syncLock() =>
      _controller._lock(!widget.enabled || MediaQuery.accessibleNavigationOf(context));

  bool _onScroll(ScrollUpdateNotification notification) {
    final metrics = notification.metrics;
    if (metrics.axis != Axis.vertical) return false;
    if (metrics.viewportDimension < _screenHeight * _minViewportShare) return false;

    if (metrics.pixels <= metrics.minScrollExtent + _topZone ||
        metrics.maxScrollExtent - metrics.minScrollExtent < _minTravel) {
      _drift = 0;
      _controller._set(false);
      return false;
    }
    if (metrics.outOfRange) return false;

    final delta = notification.scrollDelta ?? 0;
    if (delta == 0) return false;
    if (delta.sign != _drift.sign) _drift = 0;
    _drift += delta;
    if (_drift.abs() >= _intent) _controller._set(_drift > 0);
    return false;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _CollapsibleNavScope(
    controller: _controller,
    child: NotificationListener<ScrollUpdateNotification>(
      onNotification: _onScroll,
      child: widget.child,
    ),
  );
}

class _CollapsibleNavScope extends InheritedWidget {
  const _CollapsibleNavScope({required this.controller, required super.child});

  final DsCollapsibleNavController controller;

  @override
  bool updateShouldNotify(_CollapsibleNavScope oldWidget) => controller != oldWidget.controller;
}
