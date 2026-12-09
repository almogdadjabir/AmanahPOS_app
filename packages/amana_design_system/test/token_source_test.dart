import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

/// The Figma export is the build input. It must be committed, because CI
/// regenerates from it and diffs the result.
void main() {
  test('token export is present and structurally intact', () {
    final file = File('design/variables.json');
    expect(file.existsSync(), isTrue, reason: 'missing design/variables.json');

    final json = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    final collections = json['collections'] as List<Object?>;

    expect(json['version'], 1);
    expect(collections.length, 8);

    final names = {for (final c in collections) (c as Map<String, Object?>)['name'] as String};
    expect(names, {
      'Core.Color Palette',
      'Semantic',
      'Core.Typography',
      'Core.Font',
      'Components',
      'Core.Radius',
      'Core.Space',
      'Core.Opacity',
    });

    final total = collections.fold<int>(
      0,
      (sum, c) => sum + ((c as Map<String, Object?>)['variables'] as List).length,
    );
    expect(total, 430);
  });
}
