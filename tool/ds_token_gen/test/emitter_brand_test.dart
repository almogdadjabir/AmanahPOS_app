// tool/ds_token_gen/test/emitter_brand_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:ds_token_gen/ds_token_gen.dart';
import 'package:ds_token_gen/src/emitter.dart';
import 'package:ds_token_gen/src/model.dart';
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
  test('brand declares the four Components fields', () {
    final out = emitBrand(realIndex());
    for (final field in [
      'brandBackgroundPrimary',
      'brandBackgroundSecondary',
      'brandForegroundPrimary',
      'brandForegroundSecondary',
    ]) {
      expect(out, contains('final Color $field;'), reason: field);
    }
  });

  test('brand references semantic accents, keeping tier 3 linked to tier 2', () {
    final out = emitBrand(realIndex());
    expect(out, contains('DsColors.light.accentAmanaBackgroundPrimary'));
    expect(out, contains('DsColors.dark.accentAmanaBackgroundPrimary'));
  });

  test('emits a 1 brand x 4 mode table', () {
    final out = emitBrand(realIndex());
    // Not `const`: entries read DsColors.<mode>.<field>, an instance field
    // access, which Dart never treats as a constant expression.
    expect(out, contains('static final Map<DsBrand, Map<DsThemeMode, DsBrandColors>> table'));
    for (final brand in ['amana']) {
      expect(out, contains('DsBrand.$brand:'), reason: brand);
    }
    // 1 brand x 4 modes.
    expect(RegExp(r'DsBrandColors\(').allMatches(out).length, greaterThanOrEqualTo(4));
  });

  test('throws DsError instead of silently dropping or crashing on an unknown mode', () {
    final index = DsIndex([
      DsCollection(
        name: 'Components',
        modes: const ['Amana', 'Extra'],
        tokens: const [],
      ),
    ]);
    expect(
      () => emitBrand(index),
      throwsA(isA<DsError>().having((e) => e.message, 'message', contains('Components'))),
    );
  });

  test('generateAll produces every generated file', () {
    final files = generateAll('../../packages/amana_design_system/design/variables.json');
    expect(
      files.keys,
      containsAll([
        'ds_palette.g.dart',
        'ds_semantic.g.dart',
        'ds_typography.g.dart',
        'ds_brand.g.dart',
        'ds_primitives.g.dart',
        'ds_font.g.dart',
      ]),
    );
  });
}
