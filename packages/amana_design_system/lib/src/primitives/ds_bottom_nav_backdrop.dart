import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../theme/ds_context.dart';
import 'ds_backdrop_perf.dart';
import 'ds_collapsible_nav.dart';

class DsBottomNavBackdrop extends StatelessWidget {
  const DsBottomNavBackdrop({required this.child, this.blur = true, super.key});

  final Widget child;
  final bool blur;

  static const double _sigma = 8;
  static const int _bands = 12;
  static const double _washBottom = 0.01;
  static const double _solid = 0.94;
  static const double _solidFrom = 0.4;
  static const Duration _fade = Duration(milliseconds: 250);

  @override
  Widget build(BuildContext context) {
    final scope = DsCollapsibleNav.maybeOf(context);
    final strip = scope == null
        ? _strip(context, 1)
        : ValueListenableBuilder<bool>(
            valueListenable: scope,
            builder: (context, collapsed, _) => TweenAnimationBuilder<double>(
              tween: Tween(end: collapsed ? 0 : 1),
              duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : _fade,
              curve: Curves.easeOut,
              builder: (context, t, _) => _strip(context, t),
            ),
          );

    return Stack(
      children: [
        Positioned.fill(child: IgnorePointer(child: strip)),
        child,
      ],
    );
  }

  Widget _strip(BuildContext context, double t) {
    if (t == 0) return const SizedBox.shrink();

    final c = context.ds.color;
    final wash = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            c.globalBackgroundElevated.withValues(alpha: 0),
            c.globalBackgroundElevated.withValues(alpha: _washBottom * t),
          ],
        ),
      ),
    );

    if (!blur) return wash;
    DsBackdropPerformance.ensureWatching();
    if (DsBackdropPerformance.degraded) {
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0, _solidFrom],
            colors: [
              c.globalBackgroundBase.withValues(alpha: 0),
              c.globalBackgroundBase.withValues(alpha: _solid * t),
            ],
          ),
        ),
      );
    }

    return BackdropGroup(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Column(
            children: [
              for (var band = 0; band < _bands; band++)
                Expanded(
                  child: ClipRect(
                    child: BackdropFilter.grouped(
                      filter: ui.ImageFilter.blur(
                        sigmaX: _sigma * (band + 0.5) / _bands * t,
                        sigmaY: _sigma * (band + 0.5) / _bands * t,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
            ],
          ),
          wash,
        ],
      ),
    );
  }
}
