import '../../shifts/domain/cash_expectation.dart';

const _quickPercents = [5, 10, 15, 20, 25, 50];

/// The quick percent discounts a cashier can tap, none above [maxPercent].
List<int> percentPresets({int maxPercent = 100}) => [
  for (final p in _quickPercents)
    if (p <= maxPercent) p,
];

/// True when the typed text is numerically [percent] (`10`, `10.0`, `10.00`).
bool presetMatches(String typed, int percent) =>
    Cents.parse(typed, allowNegative: false) == BigInt.from(percent * 100);
