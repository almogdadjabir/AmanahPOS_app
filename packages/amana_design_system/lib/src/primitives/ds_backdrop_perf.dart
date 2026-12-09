import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Watches real frame timings and drops the backdrop blur on devices that
/// cannot keep up.
///
/// Most of this app's users are on low-end hardware, and a [BackdropFilter] is
/// the most expensive thing this package draws: every frame it re-reads and
/// re-blurs whatever is behind it. Rather than maintain a device blocklist,
/// this samples actual raster times — if frames are consistently over budget,
/// the blur is dropped for the rest of the session and the translucent wash
/// underneath carries the effect on its own. The decision is one-way, so it
/// cannot flip back and start oscillating.
///
/// It deliberately governs nothing else. Motion is never sacrificed to it: the
/// logo pattern animates for as long as it is on screen, on every device.
abstract final class DsBackdropPerformance {
  // A 60fps frame is 16.6ms. Sustained raster above this means the device is
  // dropping frames.
  static const Duration budget = Duration(microseconds: 15000);

  // How many over-budget frames in the sample window before downgrading.
  static const int _strikes = 12;
  static const int _window = 30;

  static bool _degraded = false;
  static bool _listening = false;
  static final List<bool> _recent = <bool>[];

  // Debug (JIT) builds lag under the blur, so it only draws in profile and release.
  @visibleForTesting
  static bool debugDrawBlur = false;

  // True once the device has shown it cannot sustain the blur.
  static bool get degraded => _degraded || (kDebugMode && !debugDrawBlur);

  // Starts sampling. Safe to call repeatedly; only the first call registers.
  static void ensureWatching() {
    // Debug (JIT) frames are always over budget; judging them kills the blur for every dev.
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

  // Test-only: force the degraded path without burning 30 real frames.
  static void degradeForTest() => _degraded = true;

  // Test-only reset.
  static void resetForTest() {
    if (_listening) {
      SchedulerBinding.instance.removeTimingsCallback(_onTimings);
      _listening = false;
    }
    _degraded = false;
    _recent.clear();
  }
}
