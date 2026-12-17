import 'dart:math' as math;

import '../generated/ds_primitives.g.dart';
import 'ds_metrics.dart';

class DsScaledSpace {
  const DsScaledSpace(this._m);

  final DsMetrics _m;

  double get zero => 0;
  double get xs2 => _m.dp(DsSpace.xs2);
  double get xs => _m.dp(DsSpace.xs);
  double get sm => _m.dp(DsSpace.sm);
  double get md => _m.dp(DsSpace.md);
  double get lg => _m.dp(DsSpace.lg);
  double get xl => _m.dp(DsSpace.xl);
  double get xl2 => _m.dp(DsSpace.xl2);
  double get xl3 => _m.dp(DsSpace.xl3);
  double get xl4 => _m.dp(DsSpace.xl4);

  double call(double value) => _m.dp(value);

  /// Frame-scaled like [call], never under the 48dp minimum touch target
  /// (WCAG 2.2 / Material), so a narrow phone cannot shrink a control past it.
  double touch([double base = minTouch]) => math.max(minTouch, _m.dp(base));

  static const double minTouch = 48;
}

class DsScaledRadius {
  const DsScaledRadius(this._m);

  final DsMetrics _m;

  double get none => 0;
  double get xs => _m.dp(DsRadius.xs);
  double get sm => _m.dp(DsRadius.sm);
  double get md => _m.dp(DsRadius.md);
  double get lg => _m.dp(DsRadius.lg);
  double get xl => _m.dp(DsRadius.xl);
  double get xl2 => _m.dp(DsRadius.xl2);
  double get xl3 => _m.dp(DsRadius.xl3);
  double get full => DsRadius.full;
}
