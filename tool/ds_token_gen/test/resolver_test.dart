import 'dart:convert';
import 'dart:io';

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
  test('indexes tokens by collection and path', () {
    final index = realIndex();
    expect(index.has('Core.Color Palette', 'Gray/975'), isTrue);
    expect(index.has('Semantic', 'Global/Foreground/Primary'), isTrue);
    expect(index.has('Semantic', 'Nope'), isFalse);
  });

  test('semantic aliases resolve to a palette identifier', () {
    final index = realIndex();
    final fg = index.token('Semantic', 'Global/Foreground/Primary');
    final alias = fg.byMode['Light']! as DsAlias;

    expect(aliasTargetIdentifier(index, alias), 'gray975');
  });

  test('brand aliases resolve into Semantic, not the raw palette', () {
    final index = realIndex();
    final brand = index.token('Components', 'Brand/Background/Primary');

    final citizen = brand.byMode['Amana']! as DsAlias;
    expect(citizen.collection, 'Semantic');
    expect(aliasTargetIdentifier(index, citizen), 'accentAmanaBackgroundPrimary');
  });

  test('the real export has no alias cycles', () {
    expect(() => assertNoCycles(realIndex()), returnsNormally);
  });

  test('a cycle is reported with the path that loops', () {
    final index = DsIndex([
      DsCollection(
        name: 'C',
        modes: ['M'],
        tokens: [
          DsToken(
            collection: 'C',
            path: 'a',
            type: DsTokenType.color,
            byMode: {'M': const DsAlias('C', 'b', DsLiteral(DsColorValue(0, 0, 0, 1)))},
          ),
          DsToken(
            collection: 'C',
            path: 'b',
            type: DsTokenType.color,
            byMode: {'M': const DsAlias('C', 'a', DsLiteral(DsColorValue(0, 0, 0, 1)))},
          ),
        ],
      ),
    ]);
    expect(
      () => assertNoCycles(index),
      throwsA(isA<DsError>().having((e) => e.message, 'message', contains('cycle'))),
    );
  });
}
