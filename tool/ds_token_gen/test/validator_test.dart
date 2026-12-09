import 'dart:convert';
import 'dart:io';

import 'package:ds_token_gen/src/model.dart';
import 'package:ds_token_gen/src/parser.dart';
import 'package:ds_token_gen/src/resolver.dart';
import 'package:ds_token_gen/src/validator.dart';
import 'package:test/test.dart';

DsIndex realIndex() => DsIndex(
  parseExport(
    jsonDecode(File('../../packages/amana_design_system/design/variables.json').readAsStringSync())
        as Map<String, Object?>,
  ),
);

void main() {
  test('the real export validates', () {
    expect(() => validate(realIndex()), returnsNormally);
  });

  test('contrast ratio matches the WCAG reference values', () {
    expect(contrastRatio(0xFF000000, 0xFFFFFFFF), closeTo(21, 0.01));
    expect(contrastRatio(0xFFFFFFFF, 0xFFFFFFFF), closeTo(1, 0.01));
    // #767676 on white is the canonical 4.5:1 boundary.
    expect(contrastRatio(0xFF767676, 0xFFFFFFFF), closeTo(4.54, 0.05));
  });

  test('body text meets WCAG AA against its background in every mode', () {
    final index = realIndex();
    final fg = index.token('Semantic', 'Global/Foreground/Primary');
    final bg = index.token('Semantic', 'Global/Background/Base');

    for (final mode in ['Light', 'Dark', 'Light HC', 'Dark HC']) {
      final ratio = contrastRatio(_argb(fg.byMode[mode]!), _argb(bg.byMode[mode]!));
      expect(ratio, greaterThanOrEqualTo(4.5), reason: '$mode foreground/background');
    }
  });

  test('high-contrast modes clear AAA', () {
    final index = realIndex();
    final fg = index.token('Semantic', 'Global/Foreground/Primary');
    final bg = index.token('Semantic', 'Global/Background/Base');

    for (final mode in ['Light HC', 'Dark HC']) {
      expect(
        contrastRatio(_argb(fg.byMode[mode]!), _argb(bg.byMode[mode]!)),
        greaterThanOrEqualTo(7),
        reason: mode,
      );
    }
  });

  test('rejects a weight the font cannot render', () {
    expect(kValidWeights, [400, 500, 600, 700]);
    expect(weightForName('Semibold'), 600);
    expect(() => weightForName('Heavy'), throwsA(isA<DsError>()));
    expect(() => weightForName('Thin'), throwsA(isA<DsError>()));
  });

  test('rejects a token whose name cannot form an identifier', () {
    final index = DsIndex([
      DsCollection(
        name: 'C',
        modes: ['M'],
        tokens: [
          DsToken(
            collection: 'C',
            path: '///',
            type: DsTokenType.float,
            byMode: {'M': const DsLiteral(1)},
          ),
        ],
      ),
    ]);
    expect(() => validate(index), throwsA(isA<DsError>()));
  });
}

int _argb(DsValue v) {
  final literal = v is DsAlias ? v.resolved : v;
  return ((literal as DsLiteral).value as DsColorValue).argb;
}
