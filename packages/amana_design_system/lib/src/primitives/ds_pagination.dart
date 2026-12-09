import 'package:flutter/widgets.dart';

import '../generated/ds_primitives.g.dart';
import '../theme/ds_context.dart';
import '../theme/ds_motion.dart';
import '../theme/ds_strings.dart';

class DsPagination extends StatelessWidget {
  const DsPagination.page({required this.count, required this.index, super.key})
    : _isSteps = false,
      _isDots = false;

  const DsPagination.steps({required this.count, required this.index, super.key})
    : _isSteps = true,
      _isDots = false;

  const DsPagination.dots({required this.count, required this.index, super.key})
    : _isSteps = false,
      _isDots = true;
  final int count;
  final int index;
  final bool _isSteps;
  final bool _isDots;
  static const double _dot = 12;
  static const double _gap = DsSpace.sm;
  static const double _inset = DsSpace.xs2;
  static const double _stride = _dot + _gap;
  static const double _pill = _dot + 2 * _inset;
  static const Duration _move = Duration(milliseconds: 220);
  static const Duration _dotsMove = Duration(milliseconds: 350);

  @override
  Widget build(BuildContext context) {
    if (_isDots) return _dots(context);
    if (count <= 0) return const SizedBox.shrink();

    final ds = context.ds;
    final space = ds.space;
    final duration = MediaQuery.disableAnimationsOf(context) ? Duration.zero : _move;
    final current = index.clamp(0, count - 1).toInt();

    return Semantics(
      container: true,
      liveRegion: true,
      label: DsStrings.fill(DsStringsScope.of(context).pageOf, [current + 1, count]),
      child: Stack(
        children: [
          AnimatedPositionedDirectional(
            start: _isSteps ? 0 : space(current * _stride),
            width: space(_pill + (_isSteps ? current * _stride : 0)),
            top: 0,
            bottom: 0,
            duration: duration,
            curve: Curves.easeOut,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: ds.brand.brandBackgroundPrimary,
                borderRadius: BorderRadius.circular(ds.radius.full),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(space(_inset)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: space(_gap),
              children: [
                for (var i = 0; i < count; i++)
                  AnimatedContainer(
                    width: space(_dot),
                    height: space(_dot),
                    duration: duration,
                    curve: Curves.easeOut,
                    decoration: BoxDecoration(
                      color: _dotColor(ds, i, current),
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dots(BuildContext context) {
    if (count < 2 || count > 10) return const SizedBox.shrink();
    final ds = context.ds;
    final space = ds.space;
    final duration = MediaQuery.disableAnimationsOf(context) ? Duration.zero : _dotsMove;
    final current = index;
    return Semantics(
      container: true,
      label: current < 0 || current >= count
          ? null
          : DsStrings.fill(DsStringsScope.of(context).pageOf, [current + 1, count]),
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: space(4),
          children: [
            for (var i = 0; i < count; i++)
              AnimatedContainer(
                width: space(i == current ? 16 : 6),
                height: space(6),
                duration: duration,
                curve: DsMotion.sheet,
                decoration: BoxDecoration(
                  color: i == current
                      ? ds.brand.brandBackgroundPrimary
                      : ds.color.globalForegroundDisabled,
                  borderRadius: BorderRadius.circular(ds.radius.full),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Color _dotColor(DsTokens ds, int i, int current) {
    if (i == current) return ds.color.globalForegroundOnAccent;
    if (_isSteps && i < current) return ds.brand.brandBackgroundTertiary;
    return ds.color.globalForegroundDisabled;
  }
}
