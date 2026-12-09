import 'package:flutter/painting.dart';

abstract final class DsEffects {
  static List<BoxShadow> shadowDefault(Color color) => [
    BoxShadow(color: color, offset: const Offset(0, 6), blurRadius: 16, spreadRadius: -4),
  ];

  static List<BoxShadow> shadowCard(Color color) => [
    BoxShadow(color: color, offset: const Offset(0, 36), blurRadius: 16, spreadRadius: -24),
  ];

  static List<BoxShadow> shadowLogo(double k) => [
    BoxShadow(
      color: const Color(0x1F000000),
      offset: Offset(0, 12 * k),
      blurRadius: 60 * k,
      spreadRadius: -12 * k,
    ),
  ];

  /// A soft, blurred glow in the brand/error colour: the one piece of
  /// emphasis a focused field gets, instead of a second hard ring stacked
  /// outside its border.
  static List<BoxShadow> shadowFocus(Color color) => [
    BoxShadow(color: color.withValues(alpha: 0.22), blurRadius: 10, spreadRadius: 0.5),
  ];
}
