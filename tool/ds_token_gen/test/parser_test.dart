import 'dart:convert';
import 'dart:io';

import 'package:ds_token_gen/src/model.dart';
import 'package:ds_token_gen/src/parser.dart';
import 'package:test/test.dart';

List<DsCollection> loadReal() => parseExport(
  jsonDecode(File('../../packages/amana_design_system/design/variables.json').readAsStringSync())
      as Map<String, Object?>,
);

void main() {
  test('parses every collection, mode and token', () {
    final collections = loadReal();
    expect(collections.length, 8);

    final byName = {for (final c in collections) c.name: c};
    expect(byName['Semantic']!.modes, ['Light', 'Dark', 'Light HC', 'Dark HC']);
    expect(byName['Semantic']!.tokens.length, 79);
    expect(byName['Core.Color Palette']!.tokens.length, 262);
    expect(byName['Components']!.modes, ['Amana']);
    expect(byName['Core.Typography']!.modes, ['Regular', 'Large']);
  });

  test('reads a literal colour and converts to ARGB', () {
    final palette = loadReal().firstWhere((c) => c.name == 'Core.Color Palette');
    final gray25 = palette.tokens.firstWhere((t) => t.path == 'Gray/25');

    expect(gray25.type, DsTokenType.color);
    final value = gray25.byMode['Default']! as DsLiteral;
    // 0.9803921580314636 * 255 -> 250
    expect((value.value as DsColorValue).argb, 0xFFFAFAFA);
  });

  test('reads an alias and keeps both target and resolved value', () {
    final semantic = loadReal().firstWhere((c) => c.name == 'Semantic');
    final fg = semantic.tokens.firstWhere((t) => t.path == 'Global/Foreground/Primary');

    final light = fg.byMode['Light']! as DsAlias;
    expect(light.collection, 'Core.Color Palette');
    expect(light.path, 'Gray/975');
    expect(((light.resolved as DsLiteral).value as DsColorValue).argb, 0xFF0A0A0C);
  });

  test('rejects an unknown token type', () {
    expect(
      () => parseExport({
        'version': 1,
        'collections': [
          {
            'name': 'X',
            'modes': ['Default'],
            'variables': [
              {
                'name': 'a',
                'type': 'gradient',
                'valuesByMode': {'Default': 1},
              },
            ],
          },
        ],
      }),
      throwsA(isA<DsError>()),
    );
  });

  test('a same-mode-space alias with no export snapshot resolves via chase', () {
    final semantic = loadReal().firstWhere((c) => c.name == 'Semantic');
    final scrim = semantic.tokens.firstWhere((t) => t.path == 'Overlay/Scrim');
    final light = scrim.byMode['Light']! as DsAlias;

    expect(light.collection, 'Semantic');
    expect(light.path, 'Global/Background/Base');
    expect(light.resolved, isNotNull);
    final argb = (light.resolved! as DsLiteral).value as DsColorValue;
    // Global/Background/Base -> Core.Color Palette::Gray/100 in Light.
    expect(argb.argb, 0xFFF2F2F7);
  });

  test('a cross-mode-space alias with no matching target mode stays null', () {
    final components = loadReal().firstWhere((c) => c.name == 'Components');
    final brandBg = components.tokens.firstWhere((t) => t.path == 'Brand/Background/Primary');
    final citizen = brandBg.byMode['Amana']! as DsAlias;

    expect(citizen.collection, 'Semantic');
    expect(citizen.path, 'Accent/Amana/Background/Primary');
    // Components modes (Amana) don't exist in Semantic's mode space
    // (Light...) -- correctly unresolved, not fabricated.
    expect(citizen.resolved, isNull);
  });
}
