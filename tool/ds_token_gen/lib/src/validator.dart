import 'dart:math' as math;

import 'package:ds_token_gen/src/model.dart';
import 'package:ds_token_gen/src/naming.dart';
import 'package:ds_token_gen/src/resolver.dart';

// Google Sans exposes wght 400-700. Thin/Light/Heavy exist as tokens but
// cannot render, so they are rejected rather than silently rounded.
const List<int> kValidWeights = [400, 500, 600, 700];

const Map<String, int> _weightNames = {
  'Thin': 100,
  'Light': 300,
  'Regular': 400,
  'Medium': 500,
  'Semibold': 600,
  'Bold': 700,
  'Heavy': 900,
};

int weightForName(String name) {
  final weight = _weightNames[name];
  if (weight == null) throw DsError('Unknown weight "$name".');
  if (!kValidWeights.contains(weight)) {
    throw DsError(
      'Weight "$name" ($weight) is outside Google Sans wght 400-700 and cannot render.',
    );
  }
  return weight;
}

double _luminance(int argb) {
  double channel(int shift) {
    final v = ((argb >> shift) & 0xFF) / 255;
    return v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0);
}

double contrastRatio(int argbA, int argbB) {
  final a = _luminance(argbA);
  final b = _luminance(argbB);
  final lighter = math.max(a, b);
  final darker = math.min(a, b);
  return (lighter + 0.05) / (darker + 0.05);
}

void validate(DsIndex index) {
  assertNoCycles(index);

  final seen = <String, String>{};
  for (final collection in index.collections) {
    for (final token in collection.tokens) {
      // Throws if the name cannot form a legal identifier.
      final id = dartIdentifier(token.path);

      final key = '${collection.name}::$id';
      final clash = seen[key];
      if (clash != null && clash != token.path) {
        throw DsError(
          'Tokens "$clash" and "${token.path}" in ${collection.name} both '
          'produce identifier "$id".',
        );
      }
      seen[key] = token.path;

      for (final mode in collection.modes) {
        if (!token.byMode.containsKey(mode)) {
          throw DsError('Token "${collection.name}::${token.path}" is missing mode "$mode".');
        }
      }
    }
  }
}
