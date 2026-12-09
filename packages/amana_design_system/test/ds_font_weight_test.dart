import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('withWeight sets a static font weight and keeps the rest', () {
    final base = DsTextStyles.regular.footnote;
    final style = base.withWeight(500);
    expect(style.fontWeight, FontWeight.w500);
    expect(style.fontSize, base.fontSize);
    expect(style.fontFamily, DsFont.family);
  });

  test('every role is Geist with an Arabic fallback and no variation axes', () {
    for (final s in [DsTextStyles.regular.body, DsTextStyles.regularDark.title1]) {
      expect(s.fontFamily, 'Geist');
      expect(s.fontFamilyFallback, contains('IBMPlexSansArabic'));
      expect(s.fontVariations, isNull);
    }
  });
}
