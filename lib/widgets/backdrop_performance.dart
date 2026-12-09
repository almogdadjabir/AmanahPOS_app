import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Watches real frame timings and drops the backdrop blur on devices that
/// cannot keep up. Ported 1:1 from Baraka's DsBackdropPerformance.
///
/// A [BackdropFilter] re-reads and re-blurs whatever is behind it every frame.
/// Instead of a device blocklist this samples actual frame times: if frames are
/// consistently over budget the blur is dropped for the rest of the session and
/// the translucent wash carries the effect alone. One-way, so it cannot
/// oscillate.
abstract final class BackdropPerformance {
  static const Duration budget = Duration(microseconds: 15000);
  static const int _strikes = 12;
  static const int _window = 30;

  static bool _degraded = false;
  static bool _listening = false;
  static final List<bool> _recent = <bool>[];

  /// Debug (JIT) builds lag under the blur, so it only draws in profile and
  /// release unless a test flips this.
  @visibleForTesting
  static bool debugDrawBlur = false;

  static bool get degraded => _degraded || (kDebugMode && !debugDrawBlur);

  static void ensureWatching() {
    if (kDebugMode || _listening || _degraded) return;
    _listening = true;
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
  }

  static void _onTimings(List<FrameTiming> timings) {
    if (_degraded) return;
    for (final t in timings) {
      _recent.add(t.rasterDuration > budget || t.buildDuration > budget);
      if (_recent.length > _window) _recent.removeAt(0);
    }
    if (_recent.length < _window) return;
    if (_recent.where((over) => over).length >= _strikes) {
      _degraded = true;
      SchedulerBinding.instance.removeTimingsCallback(_onTimings);
      _listening = false;
    }
  }

  @visibleForTesting
  static void degradeForTest() => _degraded = true;

  @visibleForTesting
  static void resetForTest() {
    if (_listening) {
      SchedulerBinding.instance.removeTimingsCallback(_onTimings);
      _listening = false;
    }
    _degraded = false;
    _recent.clear();
  }
}
