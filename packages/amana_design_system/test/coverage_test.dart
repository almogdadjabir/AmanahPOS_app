import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every token in the Figma export must reach Dart. A silently dropped token
/// is the failure mode this catches.
void main() {
  late Map<String, Object?> export;

  setUpAll(() {
    export = jsonDecode(File('design/variables.json').readAsStringSync()) as Map<String, Object?>;
  });

  String generated(String name) => File('lib/src/generated/$name').readAsStringSync();

  List<String> pathsOf(String collectionName) {
    final collections = export['collections'] as List;
    final collection = collections.cast<Map<String, Object?>>().firstWhere(
      (c) => c['name'] == collectionName,
    );
    return [
      for (final v in collection['variables'] as List)
        (v as Map<String, Object?>)['name'] as String,
    ];
  }

  test('every palette token appears in the generated palette', () {
    final out = generated('ds_palette.g.dart');
    for (final path in pathsOf('Core.Color Palette')) {
      expect(out, contains('`Core.Color Palette/$path`'), reason: path);
    }
  });

  test('every semantic token appears in the generated semantic file', () {
    final out = generated('ds_semantic.g.dart');
    for (final path in pathsOf('Semantic')) {
      expect(out, contains('`Semantic/$path`'), reason: path);
    }
  });

  test('every space, radius and opacity token appears', () {
    final out = generated('ds_primitives.g.dart');
    for (final collection in ['Core.Space', 'Core.Radius', 'Core.Opacity']) {
      for (final path in pathsOf(collection)) {
        expect(out, contains('`$collection/$path`'), reason: '$collection/$path');
      }
    }
  });

  test('every Components token appears', () {
    final out = generated('ds_brand.g.dart');
    for (final path in pathsOf('Components')) {
      expect(out, contains('`Components/$path`'), reason: path);
    }
  });
}
