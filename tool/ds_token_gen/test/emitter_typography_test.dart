import 'dart:convert';
import 'dart:io';

import 'package:ds_token_gen/src/emitter.dart';
import 'package:ds_token_gen/src/parser.dart';
import 'package:ds_token_gen/src/resolver.dart';
import 'package:test/test.dart';

DsIndex realIndex() => DsIndex(
  parseExport(
    jsonDecode(File('../../packages/amana_design_system/design/variables.json').readAsStringSync())
        as Map<String, Object?>,
  ),
);

void main() {
  test('declares the 11 roles', () {
    final out = emitTypography(realIndex());
    for (final role in [
      'largeTitle',
      'title1',
      'title2',
      'title3',
      'headline',
      'body',
      'callout',
      'subheadline',
      'footnote',
      'caption1',
      'caption2',
    ]) {
      expect(out, contains('final TextStyle $role;'), reason: role);
    }
    expect(RegExp(r'  final TextStyle ').allMatches(out).length, 11);
  });

  test('body converts line height to a multiplier and keeps tracking', () {
    final out = emitTypography(realIndex());
    expect(out, contains('fontSize: 17'));
    expect(out, contains('height: 24 / 17'));
    expect(out, contains('letterSpacing: -0.41'));
  });

  test('every style opts into even leading distribution', () {
    final out = emitTypography(realIndex());
    // 11 roles x 2 scales x light/dark.
    expect(
      RegExp(r'leadingDistribution: TextLeadingDistribution\.even').allMatches(out).length,
      44,
    );
  });

  test('weights are static fontWeight values (Geist), not variation axes', () {
    final out = emitTypography(realIndex());
    expect(out, contains('fontWeight: FontWeight.w700'));
    expect(out, contains('fontWeight: FontWeight.w400'));
    expect(out, isNot(contains('FontVariation')));
    expect(out, isNot(contains('fontVariations')));
  });

  test('emits both scales', () {
    final out = emitTypography(realIndex());
    expect(out, contains('static const DsTextStyles regular = DsTextStyles('));
    expect(out, contains('static const DsTextStyles large = DsTextStyles('));
    // Large scale body is 23/32.
    expect(out, contains('height: 32 / 23'));
  });

  test('every style falls back to the Arabic family', () {
    final out = emitTypography(realIndex());
    expect(RegExp(r'fontFamilyFallback: DsFont\.fallback').allMatches(out).length, 44);
  });

  test('withWeight sets a static fontWeight', () {
    final out = emitFont(realIndex());
    expect(out, contains('TextStyle withWeight(int weight)'));
  });
}
