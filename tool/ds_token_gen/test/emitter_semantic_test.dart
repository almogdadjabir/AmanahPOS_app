// tool/ds_token_gen/test/emitter_semantic_test.dart
import 'dart:convert';
import 'dart:io';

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
  test('declares all 79 semantic fields with Figma-literal names', () {
    final out = emitSemantic(realIndex());

    expect(out, contains('class DsColors'));
    expect(out, contains('final Color globalForegroundPrimary;'));
    expect(out, contains('final Color systemNegativeBackgroundSecondary;'));
    expect(out, contains('final Color accentAmanaForegroundPrimary;'));
    expect(out, contains('final Color overlayScrimFade;'));
    expect(RegExp(r'  final Color ').allMatches(out).length, 79);
  });

  test('emits one const instance per mode', () {
    final out = emitSemantic(realIndex());
    for (final name in ['light', 'dark', 'lightHc', 'darkHc']) {
      expect(out, contains('static const DsColors $name = DsColors('));
    }
  });

  test('aliases reference the palette constant, not a copied hex', () {
    final out = emitSemantic(realIndex());
    // Global/Foreground/Primary -> Gray/975 in Light.
    expect(out, contains('globalForegroundPrimary: DsPalette.gray975'));
  });

  test('a non-alias literal still emits a Color', () {
    final out = emitSemantic(realIndex());
    // Stroke/HC Only/Default is a transparent literal in Light.
    expect(out, contains('strokeHcOnlyDefault:'));
  });

  test('throws DsError instead of silently dropping or crashing on an unknown mode', () {
    final index = DsIndex([
      DsCollection(
        name: 'Semantic',
        modes: const ['Light', 'Dark', 'Light HC', 'Dark HC', 'Extra'],
        tokens: const [],
      ),
    ]);
    expect(
      () => emitSemantic(index),
      throwsA(isA<DsError>().having((e) => e.message, 'message', contains('Semantic'))),
    );
  });
}
