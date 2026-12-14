import 'package:flutter/painting.dart';

/// Shadows. Rule: in-content cards are flat (separated by fill contrast, not
/// shadow); only floating surfaces get a soft, black, low-opacity shadow, via
/// `context.ds.layers.floating`. No coloured glows, ever.
abstract final class DsEffects {
  /// Cards are flat. Kept so call sites stay valid; always empty.
  static List<BoxShadow> shadowDefault(Color color) => const <BoxShadow>[];

  static List<BoxShadow> shadowLogo(double k) => [
    BoxShadow(
      color: const Color(0x1F000000),
      offset: Offset(0, 12 * k),
      blurRadius: 60 * k,
      spreadRadius: -12 * k,
    ),
  ];
}
