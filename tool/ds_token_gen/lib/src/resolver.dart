import 'package:ds_token_gen/src/model.dart';
import 'package:ds_token_gen/src/naming.dart';

class DsIndex {
  DsIndex(this.collections) {
    for (final c in collections) {
      for (final t in c.tokens) {
        _byKey['${c.name}::${t.path}'] = t;
      }
    }
  }

  final List<DsCollection> collections;
  final Map<String, DsToken> _byKey = {};

  bool has(String collection, String path) => _byKey.containsKey('$collection::$path');

  DsToken token(String collection, String path) {
    final found = _byKey['$collection::$path'];
    if (found == null) throw DsError('No token "$collection::$path".');
    return found;
  }

  DsCollection collection(String name) =>
      collections.firstWhere((c) => c.name == name, orElse: () => throw DsError('No "$name".'));
}

// The identifier an alias should reference, so emitted tiers stay linked
// instead of duplicating a hex.
String? aliasTargetIdentifier(DsIndex index, DsAlias alias) {
  if (!index.has(alias.collection, alias.path)) return null;
  return dartIdentifier(alias.path);
}

void assertNoCycles(DsIndex index) {
  final visiting = <String>{};
  final done = <String>{};

  void walk(String collection, String path, List<String> trail) {
    final key = '$collection::$path';
    if (done.contains(key)) return;
    if (!visiting.add(key)) {
      throw DsError('Alias cycle: ${[...trail, key].join(' -> ')}');
    }

    if (index.has(collection, path)) {
      for (final value in index.token(collection, path).byMode.values) {
        if (value is DsAlias) walk(value.collection, value.path, [...trail, key]);
      }
    }

    visiting.remove(key);
    done.add(key);
  }

  for (final c in index.collections) {
    for (final t in c.tokens) {
      walk(c.name, t.path, const []);
    }
  }
}
