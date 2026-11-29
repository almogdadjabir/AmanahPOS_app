import 'package:amana_pos/features/pos/domain/discount_presets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('offers the quick percent set by default', () {
    expect(percentPresets(), [5, 10, 15, 20, 25, 50]);
  });

  test('never offers a preset above the cap', () {
    expect(percentPresets(maxPercent: 20), [5, 10, 15, 20]);
    expect(percentPresets(maxPercent: 4), isEmpty);
  });

  test('a preset matches the typed text numerically', () {
    expect(presetMatches('10', 10), isTrue);
    expect(presetMatches('10.0', 10), isTrue);
    expect(presetMatches('10.5', 10), isFalse);
    expect(presetMatches('', 10), isFalse);
    expect(presetMatches('abc', 10), isFalse);
  });
}
