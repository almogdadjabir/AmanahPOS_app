/// Motion durations for screens. Package primitives keep their own timings;
/// screen code takes these instead of writing `Duration(milliseconds: ..)`.
abstract final class DsDuration {
  /// Press feedback, small swaps.
  static const Duration fast = Duration(milliseconds: 90);

  /// Cross-fades of a status line or label.
  static const Duration quick = Duration(milliseconds: 150);

  /// Default UI transition.
  static const Duration base = Duration(milliseconds: 200);

  /// Panels and larger moves.
  static const Duration medium = Duration(milliseconds: 300);

  /// Success / error settle before the flow moves on.
  static const Duration settle = Duration(milliseconds: 350);

  /// How long a wrong entry stays visible before the field clears.
  static const Duration hold = Duration(milliseconds: 900);

  /// One sweep of an indeterminate progress bar.
  static const Duration sweep = Duration(milliseconds: 1400);
}
