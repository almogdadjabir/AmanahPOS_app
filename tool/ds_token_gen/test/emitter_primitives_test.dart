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
  test('palette emits every colour as a const with its Figma path', () {
    final out = emitPalette(realIndex());

    expect(out, contains('GENERATED'));
    expect(out, contains('abstract final class DsPalette'));
    expect(out, contains('/// `Core.Color Palette/Gray/975`'));
    expect(out, contains('static const Color gray975 = Color(0xFF0A0A0C);'));
    expect(out, contains('static const Color gray25 = Color(0xFFFAFAFA);'));
    // 262 palette colours.
    expect(RegExp(r'static const Color ').allMatches(out).length, 262);
  });

  test('space and radius emit the values the old constants already use', () {
    final out = emitPrimitives(realIndex());

    expect(out, contains('static const double zero = 0;'));
    expect(out, contains('static const double xs2 = 4;'));
    expect(out, contains('static const double md = 16;'));
    expect(out, contains('static const double xl4 = 40;'));

    expect(out, contains('abstract final class DsRadius'));
    expect(out, contains('static const double full = 80;'));
  });

  test('opacity converts percentages to 0..1', () {
    final out = emitPrimitives(realIndex());
    expect(out, contains('static const double o0 = 0;'));
    expect(out, contains('static const double o50 = 0.5;'));
    expect(out, contains('static const double o100 = 1;'));
  });

  test('font emits Geist with an Arabic fallback and a static weight helper', () {
    final out = emitFont(realIndex());
    expect(out, contains("static const String family = 'Geist';"));
    expect(out, contains('static const List<String> fallback'));
    expect(out, contains('static FontWeight weight(int value)'));
  });
}
