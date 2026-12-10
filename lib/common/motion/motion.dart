import 'dart:ui';

import 'package:flutter/foundation.dart';

/// App-wide motion switch. Context-free so it can be read from the static
/// router, flutter_animate call sites, and widgets alike. Owned by ThemeBloc.
class Motion {
  Motion._();

  static final ValueNotifier<bool> animationsEnabled = ValueNotifier<bool>(
    true,
  );

  /// The phone's "remove animations" (Android) or "reduce motion" (iOS)
  /// switch. Read live, so no listener is needed. Replaceable in tests.
  @visibleForTesting
  static bool Function() phoneReducesMotion = _phoneReducesMotion;

  static bool _phoneReducesMotion() {
    final features = PlatformDispatcher.instance.accessibilityFeatures;
    return features.disableAnimations || features.reduceMotion;
  }

  static bool get on => animationsEnabled.value && !phoneReducesMotion();

  static set on(bool value) => animationsEnabled.value = value;

  /// [full] when motion is on, [Duration.zero] when off.
  static Duration duration(Duration full) => on ? full : Duration.zero;
}
