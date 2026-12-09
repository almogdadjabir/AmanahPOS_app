import 'package:ds_token_gen/src/model.dart';

List<DsCollection> parseExport(Map<String, Object?> json) {
  final raw = json['collections'];
  if (raw is! List) throw DsError('Export has no "collections" list.');

  final collections = [for (final entry in raw) _collection(entry as Map<String, Object?>)];

  final byKey = <String, DsToken>{
    for (final c in collections)
      for (final t in c.tokens) '${c.name}::${t.path}': t,
  };

  // The raw export sometimes omits `resolved` for a real alias (Figma just
  // didn't snapshot it). Recover it by walking the alias graph directly,
  // but only where the target has a value for the SAME mode: a Components
  // brand alias's mode (Citizen, Events...) has no counterpart in its
  // Semantic target's modes (Light, Dark...), so those correctly stay
  // unresolved (null) rather than fabricated -- nothing downstream needs a
  // flattened value for them.
  DsValue? chase(DsAlias alias, String mode, Set<String> visiting) {
    final key = '${alias.collection}::${alias.path}';
    if (!visiting.add(key)) {
      throw DsError('Alias cycle resolving $key for mode "$mode".');
    }
    final target = byKey[key];
    final targetValue = target?.byMode[mode];
    final result = switch (targetValue) {
      null => null,
      DsLiteral() => targetValue,
      DsAlias() => targetValue.resolved ?? chase(targetValue, mode, visiting),
    };
    visiting.remove(key);
    return result;
  }

  for (final c in collections) {
    for (final t in c.tokens) {
      for (final mode in c.modes) {
        final value = t.byMode[mode];
        if (value is DsAlias && value.resolved == null) {
          t.byMode[mode] = DsAlias(value.collection, value.path, chase(value, mode, {}));
        }
      }
    }
  }

  return collections;
}

DsCollection _collection(Map<String, Object?> json) {
  final name = json['name'] as String;
  final modes = (json['modes'] as List).cast<String>();
  final variables = json['variables'] as List;

  return DsCollection(
    name: name,
    modes: modes,
    tokens: [for (final v in variables) _token(name, modes, v as Map<String, Object?>)],
  );
}

DsToken _token(String collection, List<String> modes, Map<String, Object?> json) {
  final path = json['name'] as String;
  final type = switch (json['type']) {
    'color' => DsTokenType.color,
    'float' => DsTokenType.float,
    'string' => DsTokenType.string,
    final other => throw DsError('Token "$collection::$path" has unknown type "$other".'),
  };

  final values = json['valuesByMode'] as Map<String, Object?>;
  final byMode = <String, DsValue>{};
  for (final mode in modes) {
    if (!values.containsKey(mode)) {
      throw DsError('Token "$collection::$path" has no value for mode "$mode".');
    }
    byMode[mode] = _value(collection, path, type, values[mode]);
  }

  return DsToken(collection: collection, path: path, type: type, byMode: byMode);
}

DsValue _value(String collection, String path, DsTokenType type, Object? raw) {
  if (raw is Map<String, Object?> && raw.containsKey('aliasOf')) {
    // "Core.Color Palette::Gray/975", or "::Weight/Bold" for a same-collection alias.
    final target = raw['aliasOf'] as String;
    final parts = target.split('::');
    final targetCollection = parts.first.isEmpty ? collection : parts.first;
    final rawResolved = raw['resolved'];
    return DsAlias(
      targetCollection,
      parts.last,
      rawResolved == null ? null : _value(collection, path, type, rawResolved),
    );
  }

  if (type == DsTokenType.color) {
    if (raw is! Map<String, Object?>) {
      throw DsError('Token "$collection::$path" is a colour but holds $raw.');
    }
    return DsLiteral(
      DsColorValue(
        (raw['r']! as num).toDouble(),
        (raw['g']! as num).toDouble(),
        (raw['b']! as num).toDouble(),
        (raw['a'] as num?)?.toDouble() ?? 1,
      ),
    );
  }

  return DsLiteral(raw as Object);
}
